import 'package:equatable/equatable.dart';

/// Origin of an aggregated calendar event (`personal` vs enrolled `course`).
enum CalendarEventSource {
  personal('personal'),
  course('course');

  final String apiName;

  const CalendarEventSource(this.apiName);

  static CalendarEventSource fromWire(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    return normalized == 'course'
        ? CalendarEventSource.course
        : CalendarEventSource.personal;
  }
}

/// Optional course event category when [CalendarEvent.eventSource] is `course`.
enum CalendarCourseEventType {
  lecture('Lecture'),
  lab('Lab'),
  exam('Exam'),
  meeting('Meeting'),
  assignment('Assignment'),
  quiz('Quiz'),
  other('Other');

  final String apiName;

  const CalendarCourseEventType(this.apiName);

  static CalendarCourseEventType? fromWire(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return null;
    for (final type in values) {
      if (type.apiName.toLowerCase() == normalized ||
          type.name.toLowerCase() == normalized) {
        return type;
      }
    }
    return CalendarCourseEventType.other;
  }
}

/// Pure-Dart domain entity representing an item in the user's Global Calendar
/// (either a personal event or an aggregated course event).
class CalendarEvent extends Equatable {
  static const String defaultPersonalColorHex = '#3498DB';

  final String id;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String colorHex;
  final CalendarEventSource eventSource;
  final String? courseId;
  final String? courseName;
  final CalendarCourseEventType? eventType;
  final bool isRecurring;
  final String? recurrenceGroupId;

  const CalendarEvent({
    required this.id,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    required this.colorHex,
    required this.eventSource,
    this.courseId,
    this.courseName,
    this.eventType,
    this.isRecurring = false,
    this.recurrenceGroupId,
  });

  bool get isPersonal => eventSource == CalendarEventSource.personal;

  bool get isCourse => eventSource == CalendarEventSource.course;

  CalendarEvent copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    DateTime? startDateTime,
    DateTime? endDateTime,
    String? colorHex,
    CalendarEventSource? eventSource,
    String? courseId,
    String? courseName,
    CalendarCourseEventType? eventType,
    bool? isRecurring,
    String? recurrenceGroupId,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      colorHex: colorHex ?? this.colorHex,
      eventSource: eventSource ?? this.eventSource,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      eventType: eventType ?? this.eventType,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrenceGroupId: recurrenceGroupId ?? this.recurrenceGroupId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    startDateTime,
    endDateTime,
    colorHex,
    eventSource,
    courseId,
    courseName,
    eventType,
    isRecurring,
    recurrenceGroupId,
  ];
}

/// 0ms synchronous cache seed snapshot for `CalendarBloc`.
class CalendarCacheSnapshot extends Equatable {
  final List<CalendarEvent> events;
  final bool isHydrated;

  const CalendarCacheSnapshot({
    this.events = const <CalendarEvent>[],
    this.isHydrated = false,
  });

  @override
  List<Object?> get props => [events, isHydrated];
}
