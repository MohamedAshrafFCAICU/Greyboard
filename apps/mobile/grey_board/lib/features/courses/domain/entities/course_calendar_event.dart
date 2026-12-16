import 'package:equatable/equatable.dart';

/// Backend `CalendarEventType` enum (`0..6` on request, `.ToString()` on response).
enum CourseCalendarEventType {
  lecture(0, 'Lecture', '#4A90D9'),
  lab(1, 'Lab', '#50C878'),
  exam(2, 'Exam', '#E74C3C'),
  meeting(3, 'Meeting', '#9B59B6'),
  assignment(4, 'Assignment', '#F39C12'),
  quiz(5, 'Quiz', '#E67E22'),
  other(6, 'Other', '#95A5A6');

  final int wireValue;
  final String apiName;
  final String defaultColorHex;

  const CourseCalendarEventType(
    this.wireValue,
    this.apiName,
    this.defaultColorHex,
  );

  static CourseCalendarEventType fromWire(dynamic raw) {
    if (raw is int) {
      for (final value in values) {
        if (value.wireValue == raw) return value;
      }
    }
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    final parsedInt = int.tryParse(normalized);
    if (parsedInt != null) {
      for (final value in values) {
        if (value.wireValue == parsedInt) return value;
      }
    }
    for (final value in values) {
      if (value.apiName.toLowerCase() == normalized ||
          value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return CourseCalendarEventType.other;
  }
}

/// Backend `CalendarEventSource` enum.
enum CourseCalendarEventSource {
  manual('Manual'),
  autoQuiz('AutoQuiz'),
  autoAssignment('AutoAssignment');

  final String apiName;

  const CourseCalendarEventSource(this.apiName);

  bool get isAutoSynced => this != CourseCalendarEventSource.manual;

  static CourseCalendarEventSource fromWire(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'autoquiz' || 'auto_quiz' => CourseCalendarEventSource.autoQuiz,
      'autoassignment' ||
      'auto_assignment' => CourseCalendarEventSource.autoAssignment,
      _ => CourseCalendarEventSource.manual,
    };
  }
}

/// Pure-Dart domain entity representing a Course Calendar event.
class CourseCalendarEvent extends Equatable {
  final String id;
  final String courseId;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final CourseCalendarEventType eventType;
  final CourseCalendarEventSource source;
  final String? linkedEntityId;
  final String colorHex;
  final bool isRecurring;
  final String? recurrenceGroupId;
  final String createdByUserName;
  final DateTime? createdOn;

  const CourseCalendarEvent({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    required this.eventType,
    required this.source,
    this.linkedEntityId,
    required this.colorHex,
    this.isRecurring = false,
    this.recurrenceGroupId,
    this.createdByUserName = '',
    this.createdOn,
  });

  bool get isManual => source == CourseCalendarEventSource.manual;

  bool get isAutoSynced => source.isAutoSynced;

  CourseCalendarEvent copyWith({
    String? id,
    String? courseId,
    String? title,
    String? description,
    bool clearDescription = false,
    DateTime? startDateTime,
    DateTime? endDateTime,
    CourseCalendarEventType? eventType,
    CourseCalendarEventSource? source,
    String? linkedEntityId,
    String? colorHex,
    bool? isRecurring,
    String? recurrenceGroupId,
    String? createdByUserName,
    DateTime? createdOn,
  }) {
    return CourseCalendarEvent(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      eventType: eventType ?? this.eventType,
      source: source ?? this.source,
      linkedEntityId: linkedEntityId ?? this.linkedEntityId,
      colorHex: colorHex ?? this.colorHex,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrenceGroupId: recurrenceGroupId ?? this.recurrenceGroupId,
      createdByUserName: createdByUserName ?? this.createdByUserName,
      createdOn: createdOn ?? this.createdOn,
    );
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    title,
    description,
    startDateTime,
    endDateTime,
    eventType,
    source,
    linkedEntityId,
    colorHex,
    isRecurring,
    recurrenceGroupId,
    createdByUserName,
    createdOn,
  ];
}

/// 0ms synchronous cache seed snapshot for [CourseCalendarBloc] and
/// [CourseWorkspaceTabCountsBuilder].
class CourseCalendarCacheSnapshot extends Equatable {
  final List<CourseCalendarEvent> events;
  final bool isHydrated;

  const CourseCalendarCacheSnapshot({
    this.events = const <CourseCalendarEvent>[],
    this.isHydrated = false,
  });

  @override
  List<Object?> get props => [events, isHydrated];
}
