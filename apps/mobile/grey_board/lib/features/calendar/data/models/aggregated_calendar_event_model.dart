import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_inputs.dart';

/// DTO / Hive serialization model for `AggregatedCalendarEventResponse` and
/// `UserCalendarEventResponse`.
class AggregatedCalendarEventModel extends CalendarEvent {
  static const int currentSchemaVersion = 1;

  const AggregatedCalendarEventModel({
    required super.id,
    required super.title,
    super.description,
    required super.startDateTime,
    required super.endDateTime,
    required super.colorHex,
    required super.eventSource,
    super.courseId,
    super.courseName,
    super.eventType,
    super.isRecurring,
    super.recurrenceGroupId,
  });

  factory AggregatedCalendarEventModel.fromEntity(CalendarEvent entity) {
    return AggregatedCalendarEventModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      startDateTime: entity.startDateTime.toUtc(),
      endDateTime: entity.endDateTime.toUtc(),
      colorHex: entity.colorHex,
      eventSource: entity.eventSource,
      courseId: entity.courseId,
      courseName: entity.courseName,
      eventType: entity.eventType,
      isRecurring: entity.isRecurring,
      recurrenceGroupId: entity.recurrenceGroupId,
    );
  }

  /// Parses `AggregatedCalendarEventResponse` or `UserCalendarEventResponse`.
  /// When [defaultSource] is `CalendarEventSource.personal`, absent `eventSource`
  /// defaults cleanly to `personal`.
  static AggregatedCalendarEventModel? fromJson(
    Map<String, dynamic> json, {
    bool isArabic = false,
    CalendarEventSource defaultSource = CalendarEventSource.personal,
  }) {
    final id = _str(json['id'] ?? json['Id']);
    if (id.isEmpty) return null;

    final start = CalendarGridHelper.parseUtcTimestamp(
      json['startDateTime'] ?? json['StartDateTime'],
    );
    if (start == null) return null;

    final end =
        CalendarGridHelper.parseUtcTimestamp(
          json['endDateTime'] ?? json['EndDateTime'],
        ) ??
        start;

    final rawSource = json['eventSource'] ?? json['EventSource'];
    final source = rawSource != null && rawSource.toString().trim().isNotEmpty
        ? CalendarEventSource.fromWire(rawSource)
        : defaultSource;

    final rawTitle = LocalizedFieldResolver.resolve(
      json,
      'title',
      isArabic: isArabic,
    );
    final rawDesc = LocalizedFieldResolver.resolve(
      json,
      'description',
      isArabic: isArabic,
    );
    final rawCourseName = LocalizedFieldResolver.resolve(
      json,
      'courseName',
      isArabic: isArabic,
    );
    final rawColor = _str(json['color'] ?? json['Color']);

    return AggregatedCalendarEventModel(
      id: id,
      title: rawTitle,
      description: rawDesc.isEmpty ? null : rawDesc,
      startDateTime: start,
      endDateTime: end,
      colorHex: rawColor.isNotEmpty
          ? rawColor
          : CalendarEvent.defaultPersonalColorHex,
      eventSource: source,
      courseId: source == CalendarEventSource.course
          ? _nullableStr(json['courseId'] ?? json['CourseId'])
          : null,
      courseName:
          source == CalendarEventSource.course && rawCourseName.isNotEmpty
          ? rawCourseName
          : null,
      eventType: source == CalendarEventSource.course
          ? CalendarCourseEventType.fromWire(
              json['eventType'] ?? json['EventType'],
            )
          : null,
      isRecurring: _parseBool(json['isRecurring'] ?? json['IsRecurring']),
      recurrenceGroupId: _nullableStr(
        json['recurrenceGroupId'] ?? json['RecurrenceGroupId'],
      ),
    );
  }

  static AggregatedCalendarEventModel? fromLocalJson(
    Map<String, dynamic> json,
  ) {
    return fromJson(json);
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'title': title,
    if (description != null) 'description': description,
    'startDateTime': DateFormatter.toApiUtcIso8601String(startDateTime),
    'endDateTime': DateFormatter.toApiUtcIso8601String(endDateTime),
    'color': colorHex,
    'eventSource': eventSource.apiName,
    if (courseId != null) 'courseId': courseId,
    if (courseName != null) 'courseName': courseName,
    if (eventType != null) 'eventType': eventType!.apiName,
    'isRecurring': isRecurring,
    if (recurrenceGroupId != null) 'recurrenceGroupId': recurrenceGroupId,
  };

  /// Serializes `CreateUserCalendarEventRequest`.
  static Map<String, dynamic> toCreateRequestJson(
    CreatePersonalEventInput input,
  ) {
    final trimmedDesc = input.description?.trim() ?? '';
    final trimmedColor = input.colorHex?.trim() ?? '';
    return <String, dynamic>{
      'title': input.title.trim(),
      'description': trimmedDesc.isEmpty ? null : trimmedDesc,
      'startDateTime': DateFormatter.toApiUtcIso8601String(input.startDateTime),
      'endDateTime': DateFormatter.toApiUtcIso8601String(input.endDateTime),
      'color': trimmedColor.isEmpty ? null : trimmedColor,
      'isRecurring': input.isRecurring,
      'recurrenceEndDate': input.isRecurring && input.recurrenceEndDate != null
          ? DateFormatter.toApiUtcIso8601String(input.recurrenceEndDate!)
          : null,
    };
  }

  /// Serializes `UpdateUserCalendarEventRequest`.
  static Map<String, dynamic> toUpdateRequestJson(
    UpdatePersonalEventInput input,
  ) {
    final trimmedDesc = input.description?.trim() ?? '';
    final trimmedColor = input.colorHex?.trim() ?? '';
    return <String, dynamic>{
      'title': input.title.trim(),
      'description': trimmedDesc.isEmpty ? null : trimmedDesc,
      'startDateTime': DateFormatter.toApiUtcIso8601String(input.startDateTime),
      'endDateTime': DateFormatter.toApiUtcIso8601String(input.endDateTime),
      'color': trimmedColor.isEmpty ? null : trimmedColor,
      'updateAllInGroup': input.updateAllInGroup,
    };
  }

  static String _str(dynamic raw) => raw?.toString().trim() ?? '';

  static String? _nullableStr(dynamic raw) {
    final value = _str(raw);
    return value.isEmpty ? null : value;
  }

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final s = raw?.toString().trim().toLowerCase() ?? '';
    return s == 'true' || s == '1';
  }
}
