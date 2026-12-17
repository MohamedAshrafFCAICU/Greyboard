import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_people_inputs.dart';
import '../models/course_member_model.dart';

abstract class ICoursePeopleRemoteDataSource {
  Future<CourseEnrollmentsPayloadModel> getCourseEnrollments(String courseId);

  Future<List<WaitingListRequestModel>> getWaitingList(String courseId);

  Future<void> respondToEnrollment({
    required String courseId,
    required String userId,
    required EnrollmentResponseChoice response,
  });

  Future<BulkEnrollmentRespondResultModel> respondToEnrollmentsBulk({
    required String courseId,
    required List<String> userIds,
    required EnrollmentResponseChoice response,
  });

  Future<void> manageEnrollment({
    required String courseId,
    required String userId,
    required CoursePeopleAction action,
  });

  Future<void> resetStudentDevice({
    required String courseId,
    required String studentUserId,
  });
}

class CoursePeopleRemoteDataSourceImpl
    implements ICoursePeopleRemoteDataSource {
  static const String creatorOnlyActionCode = 'CREATOR_ONLY_ACTION';
  static const String courseFullCode = 'COURSE_FULL';
  static const String alreadyInstructorCode = 'ALREADY_INSTRUCTOR';
  static const String enrollmentNotPendingCode = 'ENROLLMENT_NOT_PENDING';
  static const String enrollmentDeletedCode = 'ENROLLMENT_DELETED';
  static const String enrollmentNotFoundCode = 'ENROLLMENT_NOT_FOUND';
  static const String waitlistDisabledCode = 'WAITLIST_DISABLED';
  static const String notAStudentCode = 'NOT_A_STUDENT';

  final ApiClient apiClient;

  const CoursePeopleRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<CourseEnrollmentsPayloadModel> getCourseEnrollments(String courseId) =>
      _guard(isCourseRead: true, () async {
        final res = await apiClient.dio.get<dynamic>(
          ApiConstants.courseEnrollments(courseId),
        );
        return _parseSingle<CourseEnrollmentsPayloadModel>(
          res.data,
          res.statusCode,
          'Unexpected enrollments response.',
          CourseEnrollmentsPayloadModel.fromJson,
        );
      });

  @override
  Future<List<WaitingListRequestModel>> getWaitingList(String courseId) async {
    try {
      final res = await apiClient.dio.get<dynamic>(
        ApiConstants.courseWaitingList(courseId),
      );
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected waiting list response.');
      }
      final envelope = ApiResponse<List<WaitingListRequestModel>>.fromJson(
        data,
        (raw) {
          if (raw is! Map) return const <WaitingListRequestModel>[];
          final map = Map<String, dynamic>.from(raw);
          final list = map['pendingRequests'] ?? map['PendingRequests'];
          if (list is! List) return const <WaitingListRequestModel>[];
          return list
              .whereType<Map>()
              .map(
                (item) => WaitingListRequestModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .where((r) => r.userId.isNotEmpty)
              .toList(growable: false);
        },
      );
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: res.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data ?? const <WaitingListRequestModel>[];
    } on DioException catch (e) {
      final mapped = _toPeopleServerException(e, isCourseRead: true);
      if (mapped.errorCode == waitlistDisabledCode) {
        return const <WaitingListRequestModel>[];
      }
      throw mapped;
    }
  }

  @override
  Future<void> respondToEnrollment({
    required String courseId,
    required String userId,
    required EnrollmentResponseChoice response,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.respondToEnrollment(courseId),
      data: <String, dynamic>{
        'enrollmentUserId': userId,
        'response': response.wireValue,
      },
    );
    _ensureSuccessEnvelope(res.data, res.statusCode);
  });

  @override
  Future<BulkEnrollmentRespondResultModel> respondToEnrollmentsBulk({
    required String courseId,
    required List<String> userIds,
    required EnrollmentResponseChoice response,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.respondToEnrollmentsBulk(courseId),
      data: <String, dynamic>{
        'enrollmentUserIds': userIds,
        'response': response.wireValue,
      },
    );
    return _parseSingle<BulkEnrollmentRespondResultModel>(
      res.data,
      res.statusCode,
      'Unexpected bulk enrollment response.',
      BulkEnrollmentRespondResultModel.fromJson,
    );
  });

  @override
  Future<void> manageEnrollment({
    required String courseId,
    required String userId,
    required CoursePeopleAction action,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.manageEnrollment(courseId),
      data: <String, dynamic>{
        'enrollmentUserId': userId,
        'action': action.wireValue,
      },
    );
    _ensureSuccessEnvelope(res.data, res.statusCode);
  });

  @override
  Future<void> resetStudentDevice({
    required String courseId,
    required String studentUserId,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.resetStudentDevice(courseId, studentUserId),
    );
    _ensureSuccessEnvelope(res.data, res.statusCode);
  });

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required bool isCourseRead,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toPeopleServerException(e, isCourseRead: isCourseRead);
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

  void _ensureSuccessEnvelope(dynamic rawData, int? statusCode) {
    if (rawData == null) return;
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(
        'Unexpected enrollment mutation response.',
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

  ServerException _toPeopleServerException(
    DioException e, {
    required bool isCourseRead,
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

    final isCreatorOnly403 =
        status == 403 && msgLower.contains('only the course creator can');

    final isTargetEnrollmentNotFound =
        status == 404 &&
        !isCourseRead &&
        (msgLower.contains('enrollment for user') ||
            msgLower.contains('enrollments not found'));

    if (isCourseDeleted ||
        (status == 403 && !isCreatorOnly403) ||
        (status == 404 && !isTargetEnrollmentNotFound)) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    if (isCreatorOnly403) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: creatorOnlyActionCode,
      );
    }

    if (isTargetEnrollmentNotFound) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: enrollmentNotFoundCode,
      );
    }

    final normalizedCode = _normalizeBusinessCode(codeUpper, msgLower);

    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: normalizedCode ?? parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }

  static String? _normalizeBusinessCode(String codeUpper, String msgLower) {
    if (codeUpper == 'WAITLISTDISABLED' ||
        msgLower.contains('waitlist is not enabled')) {
      return waitlistDisabledCode;
    }
    if (codeUpper == 'COURSEFULL' ||
        msgLower.contains('maximum number of students')) {
      return courseFullCode;
    }
    if (codeUpper == 'ALREADYINSTRUCTOR' ||
        msgLower.contains('already an instructor')) {
      return alreadyInstructorCode;
    }
    if (codeUpper == 'ENROLLMENTNOTPENDING' ||
        codeUpper == 'ENROLLMENTSNOTPENDING' ||
        msgLower.contains('only pending enrollments') ||
        msgLower.contains('not in pending status')) {
      return enrollmentNotPendingCode;
    }
    if (codeUpper == 'ENROLLMENTDELETED' ||
        msgLower.contains('already been removed') ||
        msgLower.contains('enrollment has been removed')) {
      return enrollmentDeletedCode;
    }
    if (codeUpper == 'NOTASTUDENT' ||
        codeUpper == notAStudentCode ||
        msgLower.contains('only applies to students')) {
      return notAStudentCode;
    }
    return null;
  }
}
