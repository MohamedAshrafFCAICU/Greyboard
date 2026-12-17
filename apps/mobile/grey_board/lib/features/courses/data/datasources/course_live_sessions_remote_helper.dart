import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../models/course_live_session_model.dart';

/// Envelope parsers and error normalizers for [CourseLiveSessionsRemoteDataSourceImpl].
class LiveSessionRemoteMapper {
  static const String instructorOnlyErrorCode = 'INSTRUCTOR_ONLY';
  static const String sessionNotFoundErrorCode = 'SESSION_NOT_FOUND';
  static const String sessionEndedErrorCode = 'SESSION_ENDED';
  static const String sessionNotLiveErrorCode = 'SESSION_NOT_LIVE';

  const LiveSessionRemoteMapper._();

  static CourseLiveSessionModel parseSessionResponse(
    Response<dynamic> response, {
    required String fallbackCourseId,
  }) {
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const ServerException('Unexpected live session response.');
    }
    final envelope = ApiResponse<CourseLiveSessionModel>.fromJson(data, (raw) {
      if (raw is! Map) {
        throw const ServerException('Unexpected live session payload.');
      }
      return CourseLiveSessionModel.fromJson(
        Map<String, dynamic>.from(raw),
        fallbackCourseId: fallbackCourseId,
      );
    });
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: response.statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data!;
  }

  static void ensureVoidEnvelopeSuccess(dynamic data, int? statusCode) {
    if (data is Map<String, dynamic>) {
      final envelope = ApiResponse<Object?>.fromJson(data, (raw) => raw);
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
    }
  }

  static ServerException toServerException(
    DioException e, {
    required bool isCourseLevelRead,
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

    if (status == 403 &&
        (msgLower.contains('strict anti-recording') ||
            msgLower.contains('unsupported client') ||
            msgLower.contains('greyboard desktop app'))) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: CourseForbiddenClassifier.protectedClientRequiredCode,
      );
    }

    final isCourseDeleted =
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted');

    final isCourseNotFound =
        status == 404 &&
        (isCourseLevelRead ||
            (msgLower.contains('course') &&
                !msgLower.contains('session') &&
                !msgLower.contains('livesession')));

    final isCourseForbidden =
        status == 403 &&
        (isCourseLevelRead ||
            msgLower.contains('accepted member') ||
            msgLower.contains('not enrolled') ||
            msgLower.contains('access this course'));

    if (isCourseDeleted || isCourseNotFound || isCourseForbidden) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    final mappedCode = _mapKnownErrorCode(
      status,
      codeUpper,
      msgLower,
      parsed.code,
    );
    final normalizedFields = _normalizeFieldErrors(parsed.fieldErrors);
    return ServerException(
      parsed.message,
      statusCode: status,
      errorCode: mappedCode,
      validationErrors: normalizedFields.isEmpty ? null : normalizedFields,
    );
  }

  static String? _mapKnownErrorCode(
    int? status,
    String codeUpper,
    String msgLower,
    String? rawCode,
  ) {
    if (status == 403 &&
        (msgLower.contains('only the course creator or instructors') ||
            msgLower.contains('only instructors'))) {
      return instructorOnlyErrorCode;
    }
    if (status == 404 &&
        (msgLower.contains('livesession') || msgLower.contains('session'))) {
      return sessionNotFoundErrorCode;
    }
    if (codeUpper == 'SESSIONENDED' ||
        codeUpper == sessionEndedErrorCode ||
        msgLower.contains('already ended')) {
      return sessionEndedErrorCode;
    }
    if (codeUpper == 'SESSIONNOTLIVE' ||
        codeUpper == sessionNotLiveErrorCode ||
        msgLower.contains('has not started yet')) {
      return sessionNotLiveErrorCode;
    }
    return rawCode;
  }

  static Map<String, List<String>> _normalizeFieldErrors(
    Map<String, List<String>> raw,
  ) {
    if (raw.isEmpty) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      final rawKey = entry.key.trim();
      final key = rawKey.contains('.') ? rawKey.split('.').last : rawKey;
      final normalized = switch (key.toLowerCase()) {
        'title' => 'title',
        'description' => 'description',
        'scheduledat' => 'scheduledAt',
        _ => rawKey,
      };
      result[normalized] = entry.value;
    }
    return result;
  }
}
