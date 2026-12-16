import 'package:equatable/equatable.dart';

import '../../domain/entities/course_calendar_event.dart';
import '../../domain/entities/course_calendar_inputs.dart';

abstract class CourseCalendarEventBase extends Equatable {
  const CourseCalendarEventBase();

  @override
  List<Object?> get props => const <Object?>[];
}

class CourseCalendarLoadRequested extends CourseCalendarEventBase {
  final bool forceRefresh;

  const CourseCalendarLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CourseCalendarDateSelected extends CourseCalendarEventBase {
  final DateTime date;

  const CourseCalendarDateSelected(this.date);

  @override
  List<Object?> get props => [date];
}

class CourseCalendarMonthChanged extends CourseCalendarEventBase {
  final DateTime month;

  const CourseCalendarMonthChanged(this.month);

  @override
  List<Object?> get props => [month];
}

class CourseCalendarTodayRequested extends CourseCalendarEventBase {
  const CourseCalendarTodayRequested();
}

class CourseCalendarWeekStartToggled extends CourseCalendarEventBase {
  const CourseCalendarWeekStartToggled();
}

class CourseCalendarEventExpansionToggled extends CourseCalendarEventBase {
  final String eventId;

  const CourseCalendarEventExpansionToggled(this.eventId);

  @override
  List<Object?> get props => [eventId];
}

class CourseCalendarCreateRequested extends CourseCalendarEventBase {
  final CreateCourseCalendarEventInput input;

  const CourseCalendarCreateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseCalendarUpdateRequested extends CourseCalendarEventBase {
  final UpdateCourseCalendarEventInput input;

  const CourseCalendarUpdateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseCalendarDeleteRequested extends CourseCalendarEventBase {
  final DeleteCourseCalendarEventInput input;

  const CourseCalendarDeleteRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseCalendarUpdatedFromStream extends CourseCalendarEventBase {
  final List<CourseCalendarEvent> events;

  const CourseCalendarUpdatedFromStream(this.events);

  @override
  List<Object?> get props => [events];
}

class CourseCalendarRemovedFromStream extends CourseCalendarEventBase {
  const CourseCalendarRemovedFromStream();
}

class CourseCalendarFeedbackCleared extends CourseCalendarEventBase {
  const CourseCalendarFeedbackCleared();
}
