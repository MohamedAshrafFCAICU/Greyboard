import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../models/course_attendance_model.dart';

abstract class ICourseAttendanceRemoteDataSource {
  Future<List<AttendanceTopicModel>> getAllAttendances(String courseId);

  Future<List<AttendanceScanModel>> getScansByAttendanceId(
    String courseId,
    String attendanceId,
  );

  Future<List<StudentAttendanceRecordModel>> getStudentPublishedAttendance(
    String courseId, {
    required String currentUserId,
  });

  Future<GeneratedAttendanceQrModel> generateQrCode(
    GenerateAttendanceQrInput input,
  );

  Future<void> addStudentManually(AddStudentAttendanceInput input);

  Future<void> removeScan(RemoveAttendanceScanInput input);

  Future<void> deleteTopic(DeleteAttendanceTopicInput input);

  Future<void> publishGrades(PublishAttendanceGradesInput input);

  Future<void> scanCode(ScanAttendanceCodeInput input);
}

class CourseAttendanceRemoteDataSourceImpl
    implements ICourseAttendanceRemoteDataSource {
  static const String pointsRequiredCode = 'POINTS_REQUIRED';
  static const String noQrCodeCode = 'NO_QR_CODE';
  static const String alreadyAttendedCode = 'ALREADY_ATTENDED';
  static const String alreadyScannedCode = 'ALREADY_SCANNED';
  static const String invalidQrCodeCode = 'INVALID_QR_CODE';
  static const String qrCodeExpiredCode = 'QR_CODE_EXPIRED';
  static const String qrCodeCapacityReachedCode = 'QR_CODE_CAPACITY_REACHED';
  static const String scanNotRelatedCode = 'SCAN_NOT_RELATED';
  static const String attendanceDeletedCode = 'ATTENDANCE_DELETED';
  static const String alreadyPublishedCode = 'ALREADY_PUBLISHED';
  static const String studentNotFoundCode = 'STUDENT_NOT_FOUND';
  static const String targetNotFoundCode = 'TARGET_NOT_FOUND';

  final ApiClient apiClient;

  const CourseAttendanceRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<AttendanceTopicModel>> getAllAttendances(String courseId) =>
      _guard(isCourseRead: true, () async {
        final res = await apiClient.dio.get<dynamic>(
          ApiConstants.courseAttendance(courseId),
        );
        return _parseList<AttendanceTopicModel>(
          res.data,
          res.statusCode,
          'Unexpected attendance list response.',
          AttendanceTopicModel.fromJson,
          isValid: (m) => m.id.isNotEmpty,
        );
      });

  @override
  Future<List<AttendanceScanModel>> getScansByAttendanceId(
    String courseId,
    String attendanceId,
  ) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.get<dynamic>(
      ApiConstants.attendanceScans(courseId, attendanceId),
    );
    return _parseList<AttendanceScanModel>(
      res.data,
      res.statusCode,
      'Unexpected attendance scans response.',
      AttendanceScanModel.fromJson,
      isValid: (m) => m.scanId.isNotEmpty || m.studentUserId.isNotEmpty,
    );
  });

  @override
  Future<List<StudentAttendanceRecordModel>> getStudentPublishedAttendance(
    String courseId, {
    required String currentUserId,
  }) => _guard(isCourseRead: true, () async {
    final res = await apiClient.dio.get<dynamic>(
      ApiConstants.courseGradebook(courseId),
    );
    final rawData = res.data;
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(
        'Unexpected gradebook response.',
        statusCode: res.statusCode,
      );
    }
    final envelope = ApiResponse<Map<String, dynamic>>.fromJson(
      rawData,
      (raw) => raw is Map
          ? Map<String, dynamic>.from(raw)
          : const <String, dynamic>{},
    );
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: res.statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }

    final data = envelope.data!;
    final rawItems = data['gradeItems'] ?? data['GradeItems'];
    final rawStudents = data['students'] ?? data['Students'];
    if (rawItems is! List) return const <StudentAttendanceRecordModel>[];

    final normalizedUserId = currentUserId.trim().toLowerCase();
    final Map<String, double> selfGrades = <String, double>{};
    if (normalizedUserId.isNotEmpty && rawStudents is List) {
      for (final rawStudent in rawStudents) {
        if (rawStudent is! Map) continue;
        final studentMap = Map<String, dynamic>.from(rawStudent);
        final studentId =
            (studentMap['studentUserId'] ?? studentMap['StudentUserId'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
        if (studentId != normalizedUserId) continue;

        final gradesRaw = studentMap['grades'] ?? studentMap['Grades'];
        if (gradesRaw is Map) {
          for (final entry in gradesRaw.entries) {
            final key = entry.key.toString().trim().toLowerCase();
            final score = _parseNullableDouble(entry.value);
            if (key.isNotEmpty && score != null) {
              selfGrades[key] = score;
            }
          }
        }
        break;
      }
    }

    final records = <StudentAttendanceRecordModel>[];
    for (final rawItem in rawItems) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final type = (item['type'] ?? item['Type'] ?? '').toString().trim();
      if (type.toLowerCase() != 'attendance') continue;

      final gradeItemId = (item['gradeItemId'] ?? item['GradeItemId'] ?? '')
          .toString()
          .trim();
      final attendanceId =
          (item['attendanceId'] ?? item['AttendanceId'] ?? gradeItemId)
              .toString()
              .trim();
      if (gradeItemId.isEmpty && attendanceId.isEmpty) continue;

      final topicName = (item['name'] ?? item['Name'] ?? '').toString().trim();
      final totalPoints =
          _parseNullableDouble(item['totalPoints'] ?? item['TotalPoints']) ??
          0.0;
      final score = selfGrades[gradeItemId.toLowerCase()];

      records.add(
        StudentAttendanceRecordModel(
          attendanceId: attendanceId,
          gradeItemId: gradeItemId,
          topicName: topicName,
          totalPoints: totalPoints,
          score: score,
          hasAttended: score != null && score > 0,
        ),
      );
    }

    return List<StudentAttendanceRecordModel>.unmodifiable(records);
  });

  @override
  Future<GeneratedAttendanceQrModel> generateQrCode(
    GenerateAttendanceQrInput input,
  ) => _guard(isCourseRead: false, () async {
    final payload = <String, dynamic>{
      'topicName': input.topicName.trim(),
      'durationInMinutes': input.durationInMinutes,
      if (input.expectedNumberOfStudents != null)
        'expectedNumberOfStudents': input.expectedNumberOfStudents,
      if (input.points != null) 'points': input.points,
    };
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.generateAttendanceQr(input.courseId),
      data: payload,
    );
    return _parseSingle<GeneratedAttendanceQrModel>(
      res.data,
      res.statusCode,
      'Unexpected QR generation response.',
      GeneratedAttendanceQrModel.fromJson,
    );
  });

  @override
  Future<void> addStudentManually(AddStudentAttendanceInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.post<dynamic>(
          ApiConstants.attendanceAddStudent(input.courseId, input.attendanceId),
          data: <String, dynamic>{
            'studentIdInCourse': input.studentIdInCourse.trim(),
          },
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> removeScan(RemoveAttendanceScanInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.delete<dynamic>(
          ApiConstants.attendanceScanById(
            input.courseId,
            input.attendanceId,
            input.scanId,
          ),
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> deleteTopic(DeleteAttendanceTopicInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.delete<dynamic>(
          ApiConstants.attendanceById(input.courseId, input.attendanceId),
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> publishGrades(PublishAttendanceGradesInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.post<dynamic>(
          ApiConstants.publishAttendanceGrades(
            input.courseId,
            input.attendanceId,
          ),
          data: const <String, dynamic>{},
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> scanCode(ScanAttendanceCodeInput input) =>
      _guard(isCourseRead: false, isScanEndpoint: true, () async {
        final res = await apiClient.dio.post<dynamic>(
          ApiConstants.scanAttendanceQr(input.courseId),
          data: <String, dynamic>{'code': input.code.trim().toUpperCase()},
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required bool isCourseRead,
    bool isScanEndpoint = false,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toAttendanceServerException(
        e,
        isCourseRead: isCourseRead,
        isScanEndpoint: isScanEndpoint,
      );
    }
  }

  T _parseSingle<T>(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage,
    T Function(Map<String, dynamic>) mapper,
  ) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
    }
    final envelope = ApiResponse<T>.fromJson(
      rawData,
      (raw) => mapper(Map<String, dynamic>.from(raw as Map)),
    );
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data!;
  }

  List<T> _parseList<T>(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage,
    T Function(Map<String, dynamic>) mapper, {
    required bool Function(T item) isValid,
  }) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
    }
    final envelope = ApiResponse<List<T>>.fromJson(rawData, (raw) {
      if (raw is! List) return const [];
      final list = <T>[];
      for (final item in raw) {
        if (item is Map) {
          final parsed = mapper(Map<String, dynamic>.from(item));
          if (isValid(parsed)) list.add(parsed);
        }
      }
      return List<T>.unmodifiable(list);
    });
    if (!envelope.isSuccess) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data ?? const [];
  }

  void _ensureSuccessEnvelope(dynamic rawData, int? statusCode) {
    if (rawData == null) return;
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(
        'Unexpected attendance mutation response.',
        statusCode: statusCode,
      );
    }
    final envelope = ApiResponse<dynamic>.fromJson(rawData, (raw) => raw);
    if (!envelope.isSuccess) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
  }

  ServerException _toAttendanceServerException(
    DioException e, {
    required bool isCourseRead,
    required bool isScanEndpoint,
  }) {
    final parsed = DioErrorParser.parse(e);
    final status = parsed.statusCode;
    final codeUpper = parsed.code?.trim().toUpperCase() ?? '';
    final msgLower = parsed.message.toLowerCase();

    final restrictionCode = CourseForbiddenClassifier.classify(
      statusCode: status,
      errorCode: codeUpper,
      message: parsed.message,
    );
    if (restrictionCode != null) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: restrictionCode,
      );
    }

    final isCourseDeleted =
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted') ||
        msgLower.contains('already been deleted');

    final isCourseNotFound404 =
        status == 404 &&
        (isCourseRead ||
            (msgLower.contains('course') &&
                !msgLower.contains('in this course')));

    final isCreatorScanning403 =
        isScanEndpoint &&
        status == 403 &&
        msgLower.contains('course creators cannot scan');

    if (isCourseDeleted ||
        isCourseNotFound404 ||
        (status == 403 && !isCreatorScanning403)) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    if (status == 404 && !isCourseRead) {
      final isStudentMissing = msgLower.contains('no accepted student found');
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: isStudentMissing ? studentNotFoundCode : targetNotFoundCode,
      );
    }

    final normalizedCode = _normalizeBusinessCode(codeUpper, msgLower);
    return ServerException(
      parsed.message,
      statusCode: status,
      errorCode: normalizedCode ?? parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }

  static String? _normalizeBusinessCode(String codeUpper, String msgLower) {
    if (codeUpper == 'POINTSREQUIRED' ||
        msgLower.contains('points are required')) {
      return pointsRequiredCode;
    }
    if (codeUpper == 'NOQRCODE' ||
        msgLower.contains('no qr code exists for this attendance topic')) {
      return noQrCodeCode;
    }
    if (codeUpper == 'ALREADYATTENDED' ||
        msgLower.contains('already been recorded for this attendance topic')) {
      return alreadyAttendedCode;
    }
    if (codeUpper == 'ALREADYSCANNED' ||
        msgLower.contains('already recorded attendance for this topic')) {
      return alreadyScannedCode;
    }
    if (codeUpper == 'INVALIDQRCODE' ||
        msgLower.contains('qr code is invalid or does not exist')) {
      return invalidQrCodeCode;
    }
    if (codeUpper == 'QRCODEEXPIRED' ||
        msgLower.contains('qr code has expired')) {
      return qrCodeExpiredCode;
    }
    if (codeUpper == 'QRCODECAPACITYREACHED' ||
        msgLower.contains('maximum number of scans')) {
      return qrCodeCapacityReachedCode;
    }
    if (codeUpper == 'SCANNOTRELATED' ||
        msgLower.contains(
          'does not belong to the specified attendance topic',
        )) {
      return scanNotRelatedCode;
    }
    if (codeUpper == 'ATTENDANCEDELETED' ||
        msgLower.contains('attendance topic has already been deleted') ||
        msgLower.contains('attendance topic has been deleted')) {
      return attendanceDeletedCode;
    }
    if (codeUpper == 'ALREADYPUBLISHED' ||
        msgLower.contains('already been published')) {
      return alreadyPublishedCode;
    }
    return null;
  }

  static double? _parseNullableDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString().trim());
  }
}
