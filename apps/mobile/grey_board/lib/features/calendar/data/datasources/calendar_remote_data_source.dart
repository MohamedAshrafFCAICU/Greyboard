import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_inputs.dart';
import '../models/aggregated_calendar_event_model.dart';

abstract class ICalendarRemoteDataSource {
  Future<List<AggregatedCalendarEventModel>> getAggregatedEvents({
    bool isArabic = false,
  });

  Future<List<AggregatedCalendarEventModel>> createPersonalEvent(
    CreatePersonalEventInput input, {
    bool isArabic = false,
  });

  Future<AggregatedCalendarEventModel> updatePersonalEvent(
    UpdatePersonalEventInput input, {
    bool isArabic = false,
  });

  Future<void> deletePersonalEvent(DeletePersonalEventInput input);
}

class CalendarRemoteDataSourceImpl implements ICalendarRemoteDataSource {
  static const String eventDeletedCode = 'EVENT_DELETED';
  static const String eventNotFoundCode = 'EVENT_NOT_FOUND';

  final ApiClient apiClient;

  const CalendarRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<AggregatedCalendarEventModel>> getAggregatedEvents({
    bool isArabic = false,
  }) => _guard(() async {
    final res = await apiClient.dio.get<dynamic>(ApiConstants.personalCalendar);
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected calendar response.',
      isArabic: isArabic,
    );
  });

  @override
  Future<List<AggregatedCalendarEventModel>> createPersonalEvent(
    CreatePersonalEventInput input, {
    bool isArabic = false,
  }) => _guard(() async {
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.personalCalendarEvents,
      data: AggregatedCalendarEventModel.toCreateRequestJson(input),
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected create personal event response.',
      isArabic: isArabic,
      defaultSource: CalendarEventSource.personal,
    );
  });

  @override
  Future<AggregatedCalendarEventModel> updatePersonalEvent(
    UpdatePersonalEventInput input, {
    bool isArabic = false,
  }) => _guard(() async {
    final res = await apiClient.dio.put<dynamic>(
      ApiConstants.personalCalendarEventById(input.eventId),
      data: AggregatedCalendarEventModel.toUpdateRequestJson(input),
    );
    return _parseSingle(
      res.data,
      res.statusCode,
      'Unexpected update personal event response.',
      isArabic: isArabic,
      defaultSource: CalendarEventSource.personal,
    );
  });

  @override
  Future<void> deletePersonalEvent(DeletePersonalEventInput input) =>
      _guard(() async {
        await apiClient.dio.delete<dynamic>(
          ApiConstants.personalCalendarEventById(input.eventId),
          queryParameters: <String, dynamic>{'deleteAll': input.deleteAll},
        );
      });

  List<AggregatedCalendarEventModel> _parseList(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage, {
    required bool isArabic,
    CalendarEventSource defaultSource = CalendarEventSource.personal,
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
    final items = <AggregatedCalendarEventModel>[];
    for (final raw in envelope.data!) {
      if (raw is! Map) continue;
      final model = AggregatedCalendarEventModel.fromJson(
        Map<String, dynamic>.from(raw),
        isArabic: isArabic,
        defaultSource: defaultSource,
      );
      if (model != null) {
        items.add(model);
      }
    }
    items.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return items;
  }

  AggregatedCalendarEventModel _parseSingle(
    dynamic rawData,
    int? statusCode,
    String fallbackMessage, {
    required bool isArabic,
    CalendarEventSource defaultSource = CalendarEventSource.personal,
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
    final model = AggregatedCalendarEventModel.fromJson(
      envelope.data!,
      isArabic: isArabic,
      defaultSource: defaultSource,
    );
    if (model == null) {
      throw ServerException(fallbackMessage, statusCode: statusCode);
    }
    return model;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  ServerException _toServerException(DioException e) {
    final parsed = DioErrorParser.parse(e);
    final status = parsed.statusCode;
    final codeUpper = parsed.code?.trim().toUpperCase() ?? '';
    final msgLower = parsed.message.toLowerCase();

    final isEventDeleted =
        codeUpper == 'EVENTDELETED' ||
        codeUpper == 'EVENT_DELETED' ||
        msgLower.contains('calendar event has been deleted');

    if (isEventDeleted) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: eventDeletedCode,
      );
    }

    if (status == 404) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: eventNotFoundCode,
      );
    }

    return ServerException(
      parsed.message,
      statusCode: status,
      errorCode: parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }
}
