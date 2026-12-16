import 'package:equatable/equatable.dart';

import 'course_calendar_event.dart';

class CreateCourseCalendarEventInput extends Equatable {
  final String courseId;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final CourseCalendarEventType eventType;
  final bool isRecurring;
  final DateTime? recurrenceEndDate;

  const CreateCourseCalendarEventInput({
    required this.courseId,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    required this.eventType,
    this.isRecurring = false,
    this.recurrenceEndDate,
  });

  @override
  List<Object?> get props => [
    courseId,
    title,
    description,
    startDateTime,
    endDateTime,
    eventType,
    isRecurring,
    recurrenceEndDate,
  ];
}

class UpdateCourseCalendarEventInput extends Equatable {
  final String courseId;
  final String eventId;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final CourseCalendarEventType eventType;
  final bool updateAllInGroup;
  final String? recurrenceGroupId;

  const UpdateCourseCalendarEventInput({
    required this.courseId,
    required this.eventId,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    required this.eventType,
    this.updateAllInGroup = false,
    this.recurrenceGroupId,
  });

  @override
  List<Object?> get props => [
    courseId,
    eventId,
    title,
    description,
    startDateTime,
    endDateTime,
    eventType,
    updateAllInGroup,
    recurrenceGroupId,
  ];
}

class DeleteCourseCalendarEventInput extends Equatable {
  final String courseId;
  final String eventId;
  final bool deleteAll;
  final String? recurrenceGroupId;

  const DeleteCourseCalendarEventInput({
    required this.courseId,
    required this.eventId,
    this.deleteAll = false,
    this.recurrenceGroupId,
  });

  @override
  List<Object?> get props => [courseId, eventId, deleteAll, recurrenceGroupId];
}
