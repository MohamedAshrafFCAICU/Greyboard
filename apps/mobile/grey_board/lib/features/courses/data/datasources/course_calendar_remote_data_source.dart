import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_calendar_inputs.dart';
import '../models/course_calendar_event_model.dart';

abstract class ICourseCalendarRemoteDataSource {
  Future<List<CourseCalendarEventModel>> getCourseEvents(
    String courseId, {
    bool isArabic = false,
  });

  Future<List<CourseCalendarEventModel>> createEvent(
    CreateCourseCalendarEventInput input, {
    bool isArabic = false,
  });

  Future<CourseCalendarEventModel> updateEvent(
    UpdateCourseCalendarEventInput input, {
    bool isArabic = false,
  });

  Future<void> deleteEvent(DeleteCourseCalendarEventInput input);
}

class CourseCalendarRemoteDataSourceImpl
    implements ICourseCalendarRemoteDataSource {
  static const String cannotEditAutoEventCode = 'CANNOT_EDIT_AUTO_EVENT';
  static const String cannotDeleteAutoEventCode = 'CANNOT_DELETE_AUTO_EVENT';
  static const String eventDeletedCode = 'EVENT_DELETED';
  static const String eventNotFoundCode = 'EVENT_NOT_FOUND';

  final ApiClient apiClient;

  const CourseCalendarRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<CourseCalendarEventModel>> getCourseEvents(
    String courseId, {
    bool isArabic = false,
  }) => _guard(isCourseRead: true, () async {
    final res = await apiClient.dio.get<dynamic>(
      ApiConstants.courseCalendar(courseId),
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected course calendar response.',
      courseId: courseId,
      isArabic: isArabic,
    );
  });

  @override
  Future<List<CourseCalendarEventModel>> createEvent(
    CreateCourseCalendarEventInput input, {
    bool isArabic = false,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.courseCalendar(input.courseId),
      data: CourseCalendarEventModel.toCreateRequestJson(input),
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected create calendar event response.',
      courseId: input.courseId,
      isArabic: isArabic,
    );
  });

  @override
  Future<CourseCalendarEventModel> updateEvent(
    UpdateCourseCalendarEventInput input, {
    bool isArabic = false,
  }) => _guard(isCourseRead: false, () async {
    final res = await apiClient.dio.put<dynamic>(
      ApiConstants.courseCalendarEventById(input.courseId, input.eventId),
      data: CourseCalendarEventModel.toUpdateRequestJson(input),
    );
    return _parseSingle(
      res.data,
      res.statusCode,
      'Unexpected update calendar event response.',
      courseId: input.courseId,
      isArabic: isArabic,
    );
  });

  @override
  Future<void> deleteEvent(DeleteCourseCalendarEventInput input) =>
      _guard(isCourseRead: false, () async {
        await apiClient.dio.delete<dynamic>(
          ApiConstants.courseCalendarEventById(input.courseId, input.eventId),
          queryParameters: <String, dynamic>{'deleteAll': input.deleteAll},
        );
      });

  List<CourseCalendarEventModel> _parseList(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage, {
    required String courseId,
    required bool isArabic,
  }) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
    }
    final envelope = ApiResponse<List<dynamic>>.fromJson(
      rawData,
      (raw) => raw is List ? raw : const <dynamic>[],
    );
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    final items = <CourseCalendarEventModel>[];
    for (final raw in envelope.data!) {
      if (raw is! Map) continue;
      final model = CourseCalendarEventModel.fromJson(
        Map<String, dynamic>.from(raw),
        courseId: courseId,
        isArabic: isArabic,
      );
      if (model != null) {
        items.add(model);
      }
    }
    items.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return items;
  }

  CourseCalendarEventModel _parseSingle(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage, {
    required String courseId,
    required bool isArabic,
  }) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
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
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    final model = CourseCalendarEventModel.fromJson(
      envelope.data!,
      courseId: courseId,
      isArabic: isArabic,
    );
    if (model == null) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
    }
    return model;
  }

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required bool isCourseRead,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toServerException(e, isCourseRead: isCourseRead);
    }
  }

  ServerException _toServerException(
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

    final isEventDeleted =
        codeUpper == 'EVENTDELETED' ||
        codeUpper == 'EVENT_DELETED' ||
        msgLower.contains('calendar event has been deleted');

    final isCourseDeleted =
        !isEventDeleted &&
        (codeUpper == 'COURSE_DELETED' ||
            codeUpper == 'COURSEDELETED' ||
            msgLower.contains('course has been deleted'));

    final isCourseNotFound404 =
        status == 404 &&
        (isCourseRead ||
            (msgLower.contains('course') && !msgLower.contains('calendar')));

    if (isCourseDeleted || isCourseNotFound404 || status == 403) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    if (status == 404 && !isCourseRead) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: eventNotFoundCode,
      );
    }

    final normalizedCode = _normalizeBusinessCode(
      codeUpper,
      msgLower,
      isEventDeleted: isEventDeleted,
    );
    return ServerException(
      parsed.message,
      statusCode: status,
      errorCode: normalizedCode ?? parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }

  static String? _normalizeBusinessCode(
    String codeUpper,
    String msgLower, {
    required bool isEventDeleted,
  }) {
    if (isEventDeleted) return eventDeletedCode;
    if (codeUpper == 'CANNOTEDITAUTOEVENT' ||
        codeUpper == 'CANNOT_EDIT_AUTO_EVENT' ||
        msgLower.contains('cannot be edited manually')) {
      return cannotEditAutoEventCode;
    }
    if (codeUpper == 'CANNOTDELETEAUTOEVENT' ||
        codeUpper == 'CANNOT_DELETE_AUTO_EVENT' ||
        msgLower.contains('cannot be deleted manually')) {
      return cannotDeleteAutoEventCode;
    }
    return null;
  }
}
