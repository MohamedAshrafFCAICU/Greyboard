import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../models/course_gradebook_model.dart';

abstract class ICourseGradesRemoteDataSource {
  Future<CourseGradebookBundleModel> getGradebook(
    String courseId, {
    required bool isStudentView,
    required String currentUserId,
  });

  Future<void> assignStudentGrade(AssignStudentGradeInput input);

  Future<void> updateTotalPoints(UpdateGradeItemTotalPointsInput input);

  Future<void> reorderGradeItems(ReorderGradeItemsInput input);

  Future<void> importExternalGrades(ImportExternalGradesInput input);

  Future<Uint8List> downloadGradebook(String courseId);
}

class CourseGradesRemoteDataSourceImpl
    implements ICourseGradesRemoteDataSource {
  static const String instructorOnlyCode = 'INSTRUCTOR_ONLY';
  static const String gradeItemNotFoundCode = 'GRADE_ITEM_NOT_FOUND';
  static const String scoreExceedsTotalPointsCode =
      'SCORE_EXCEEDS_TOTAL_POINTS';
  static const String studentNotEnrolledCode = 'STUDENT_NOT_ENROLLED';
  static const String duplicateGradeItemIdsCode = 'DUPLICATE_GRADE_ITEM_IDS';
  static const String gradeItemNotInCourseCode = 'GRADE_ITEM_NOT_IN_COURSE';
  static const String invalidExcelFormatCode = 'INVALID_EXCEL_FORMAT';
  static const String studentNotFoundCode = 'STUDENT_NOT_FOUND';
  static const String invalidScoreCode = 'INVALID_SCORE';
  static const String negativeScoreCode = 'NEGATIVE_SCORE';

  static const String _xlsxMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  final ApiClient apiClient;

  const CourseGradesRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<CourseGradebookBundleModel> getGradebook(
    String courseId, {
    required bool isStudentView,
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
    return CourseGradebookBundleModel.fromRemoteJson(
      envelope.data!,
      courseId: courseId,
      isStudentView: isStudentView,
      currentUserId: currentUserId,
    );
  });

  @override
  Future<void> assignStudentGrade(AssignStudentGradeInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.put<dynamic>(
          ApiConstants.gradebookAssignStudentGrade(
            input.courseId,
            input.gradeItemId,
            input.studentUserId,
          ),
          data: <String, dynamic>{'score': input.score},
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> updateTotalPoints(UpdateGradeItemTotalPointsInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.put<dynamic>(
          ApiConstants.gradebookTotalPoints(input.courseId, input.gradeItemId),
          data: <String, dynamic>{'totalPoints': input.totalPoints},
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> reorderGradeItems(ReorderGradeItemsInput input) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.put<dynamic>(
          ApiConstants.gradebookReorder(input.courseId),
          data: <String, dynamic>{
            'items': input.items
                .map(
                  (e) => <String, dynamic>{
                    'gradeItemId': e.gradeItemId,
                    'orderIndex': e.orderIndex,
                  },
                )
                .toList(growable: false),
          },
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<void> importExternalGrades(ImportExternalGradesInput input) =>
      _guard(isCourseRead: false, () async {
        final MultipartFile multipartFile;
        final trimmedPath = input.filePath.trim();
        if (trimmedPath.isNotEmpty) {
          multipartFile = await MultipartFile.fromFile(
            trimmedPath,
            filename: input.fileName,
            contentType: DioMediaType.parse(_xlsxMimeType),
          );
        } else if (input.bytes != null && input.bytes!.isNotEmpty) {
          multipartFile = MultipartFile.fromBytes(
            input.bytes!,
            filename: input.fileName,
            contentType: DioMediaType.parse(_xlsxMimeType),
          );
        } else {
          throw const ServerException(
            'A valid Excel file is required.',
            statusCode: 400,
            errorCode: invalidExcelFormatCode,
          );
        }

        final formData = FormData.fromMap(<String, dynamic>{
          'file': multipartFile,
        });
        final res = await apiClient.dio.post<dynamic>(
          ApiConstants.gradebookExternalGrades(input.courseId),
          data: formData,
          options: Options(
            sendTimeout: MediaLimits.multipartRequestSendTimeout,
            receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
          ),
        );
        _ensureSuccessEnvelope(res.data, res.statusCode);
      });

  @override
  Future<Uint8List> downloadGradebook(String courseId) =>
      _guard(isCourseRead: false, () async {
        final res = await apiClient.dio.get<List<int>>(
          ApiConstants.gradebookDownload(courseId),
          options: Options(responseType: ResponseType.bytes),
        );
        final raw = res.data;
        if (raw == null || raw.isEmpty) {
          throw ServerException(
            'Empty gradebook export received.',
            statusCode: res.statusCode,
          );
        }
        return Uint8List.fromList(raw);
      });

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required bool isCourseRead,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toGradesServerException(e, isCourseRead: isCourseRead);
    }
  }

  void _ensureSuccessEnvelope(dynamic rawData, int? statusCode) {
    if (rawData == null) return;
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(
        'Unexpected gradebook mutation response.',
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

  ServerException _toGradesServerException(
    DioException e, {
    required bool isCourseRead,
  }) {
    final normalizedDio = _normalizeBytesError(e);
    final parsed = DioErrorParser.parse(normalizedDio);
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

    final isInstructorOnly403 =
        status == 403 &&
        (msgLower.contains('only instructors') ||
            msgLower.contains('creator or instructors'));

    if (isInstructorOnly403) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: instructorOnlyCode,
      );
    }

    final isCourseNotFound404 =
        status == 404 &&
        !msgLower.contains('gradeitem') &&
        !msgLower.contains('grade item') &&
        (isCourseRead ||
            (msgLower.contains('course') &&
                !msgLower.contains('in this course') &&
                !msgLower.contains('to this course')));

    if (isCourseDeleted || isCourseNotFound404 || status == 403) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    if (status == 404 && !isCourseRead) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: gradeItemNotFoundCode,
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

  static DioException _normalizeBytesError(DioException e) {
    final res = e.response;
    if (res == null || res.data is! List<int>) return e;
    try {
      final decoded = jsonDecode(utf8.decode(res.data as List<int>));
      if (decoded is Map<String, dynamic>) {
        return DioException(
          requestOptions: e.requestOptions,
          response: Response<dynamic>(
            requestOptions: res.requestOptions,
            data: decoded,
            statusCode: res.statusCode,
            headers: res.headers,
          ),
          type: e.type,
          error: e.error,
        );
      }
    } catch (_) {}
    return e;
  }

  static String? _normalizeBusinessCode(String codeUpper, String msgLower) {
    if (codeUpper == 'SCOREEXCEEDSTOTALPOINTS' ||
        msgLower.contains('cannot exceed total points')) {
      return scoreExceedsTotalPointsCode;
    }
    if (codeUpper == 'STUDENTNOTENROLLED' ||
        msgLower.contains('not an accepted student')) {
      return studentNotEnrolledCode;
    }
    if (codeUpper == 'DUPLICATEGRADEITEMIDS' ||
        msgLower.contains('duplicate gradeitem')) {
      return duplicateGradeItemIdsCode;
    }
    if (codeUpper == 'GRADEITEMNOTINCOURSE' ||
        msgLower.contains('does not belong to this course')) {
      return gradeItemNotInCourseCode;
    }
    if (codeUpper == 'INVALIDEXCELFORMAT' ||
        msgLower.contains('excel file must have') ||
        msgLower.contains('valid excel file')) {
      return invalidExcelFormatCode;
    }
    if (codeUpper == 'STUDENTNOTFOUND' ||
        (msgLower.contains('student with id') &&
            msgLower.contains('not found'))) {
      return studentNotFoundCode;
    }
    if (codeUpper == 'INVALIDSCORE' ||
        msgLower.contains('invalid score value')) {
      return invalidScoreCode;
    }
    if (codeUpper == 'NEGATIVESCORE' ||
        msgLower.contains('cannot be negative')) {
      return negativeScoreCode;
    }
    return null;
  }
}
