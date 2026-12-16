import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../../domain/entities/course_calendar_inputs.dart';

/// DTO / Hive serialization model for `CourseCalendarEventResponse`.
class CourseCalendarEventModel extends CourseCalendarEvent {
  static const int currentSchemaVersion = 1;

  const CourseCalendarEventModel({
    required super.id,
    required super.courseId,
    required super.title,
    super.description,
    required super.startDateTime,
    required super.endDateTime,
    required super.eventType,
    required super.source,
    super.linkedEntityId,
    required super.colorHex,
    super.isRecurring,
    super.recurrenceGroupId,
    super.createdByUserName,
    super.createdOn,
  });

  factory CourseCalendarEventModel.fromEntity(CourseCalendarEvent entity) {
    return CourseCalendarEventModel(
      id: entity.id,
      courseId: entity.courseId,
      title: entity.title,
      description: entity.description,
      startDateTime: entity.startDateTime.toUtc(),
      endDateTime: entity.endDateTime.toUtc(),
      eventType: entity.eventType,
      source: entity.source,
      linkedEntityId: entity.linkedEntityId,
      colorHex: entity.colorHex,
      isRecurring: entity.isRecurring,
      recurrenceGroupId: entity.recurrenceGroupId,
      createdByUserName: entity.createdByUserName,
      createdOn: entity.createdOn?.toUtc(),
    );
  }

  static CourseCalendarEventModel? fromJson(
    Map<String, dynamic> json, {
    required String courseId,
    bool isArabic = false,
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

    final type = CourseCalendarEventType.fromWire(
      json['eventType'] ?? json['EventType'],
    );
    final source = CourseCalendarEventSource.fromWire(
      json['source'] ?? json['Source'],
    );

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
    final rawColor = _str(json['color'] ?? json['Color']);

    return CourseCalendarEventModel(
      id: id,
      courseId: _str(json['courseId'] ?? json['CourseId']).isNotEmpty
          ? _str(json['courseId'] ?? json['CourseId'])
          : courseId.trim(),
      title: rawTitle,
      description: rawDesc.isEmpty ? null : rawDesc,
      startDateTime: start,
      endDateTime: end,
      eventType: type,
      source: source,
      linkedEntityId: _nullableStr(
        json['linkedEntityId'] ?? json['LinkedEntityId'],
      ),
      colorHex: rawColor.isNotEmpty ? rawColor : type.defaultColorHex,
      isRecurring: _parseBool(json['isRecurring'] ?? json['IsRecurring']),
      recurrenceGroupId: _nullableStr(
        json['recurrenceGroupId'] ?? json['RecurrenceGroupId'],
      ),
      createdByUserName: _str(
        json['createdByUserName'] ?? json['CreatedByUserName'],
      ),
      createdOn: CalendarGridHelper.parseUtcTimestamp(
        json['createdOn'] ?? json['CreatedOn'],
      ),
    );
  }

  static CourseCalendarEventModel? fromLocalJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
  }) {
    return fromJson(json, courseId: fallbackCourseId);
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'courseId': courseId,
    'title': title,
    if (description != null) 'description': description,
    'startDateTime': DateFormatter.toApiUtcIso8601String(startDateTime),
    'endDateTime': DateFormatter.toApiUtcIso8601String(endDateTime),
    'eventType': eventType.apiName,
    'source': source.apiName,
    if (linkedEntityId != null) 'linkedEntityId': linkedEntityId,
    'color': colorHex,
    'isRecurring': isRecurring,
    if (recurrenceGroupId != null) 'recurrenceGroupId': recurrenceGroupId,
    'createdByUserName': createdByUserName,
    if (createdOn != null)
      'createdOn': DateFormatter.toApiUtcIso8601String(createdOn!),
  };

  /// Serializes `CreateCourseCalendarEventRequest` (`eventType` as int `0..6`).
  static Map<String, dynamic> toCreateRequestJson(
    CreateCourseCalendarEventInput input,
  ) {
    final trimmedDesc = input.description?.trim() ?? '';
    return <String, dynamic>{
      'title': input.title.trim(),
      'description': trimmedDesc.isEmpty ? null : trimmedDesc,
      'startDateTime': DateFormatter.toApiUtcIso8601String(input.startDateTime),
      'endDateTime': DateFormatter.toApiUtcIso8601String(input.endDateTime),
      'eventType': input.eventType.wireValue,
      'isRecurring': input.isRecurring,
      'recurrenceEndDate': input.isRecurring && input.recurrenceEndDate != null
          ? DateFormatter.toApiUtcIso8601String(input.recurrenceEndDate!)
          : null,
    };
  }

  /// Serializes `UpdateCourseCalendarEventRequest` (`eventType` as int `0..6`).
  static Map<String, dynamic> toUpdateRequestJson(
    UpdateCourseCalendarEventInput input,
  ) {
    final trimmedDesc = input.description?.trim() ?? '';
    return <String, dynamic>{
      'title': input.title.trim(),
      'description': trimmedDesc.isEmpty ? null : trimmedDesc,
      'startDateTime': DateFormatter.toApiUtcIso8601String(input.startDateTime),
      'endDateTime': DateFormatter.toApiUtcIso8601String(input.endDateTime),
      'eventType': input.eventType.wireValue,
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
