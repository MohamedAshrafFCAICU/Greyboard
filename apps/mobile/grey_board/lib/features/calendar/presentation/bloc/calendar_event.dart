import 'package:equatable/equatable.dart';

import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_filter.dart';
import '../../domain/entities/calendar_inputs.dart';

abstract class CalendarEventBase extends Equatable {
  const CalendarEventBase();

  @override
  List<Object?> get props => const <Object?>[];
}

class CalendarLoadRequested extends CalendarEventBase {
  final bool forceRefresh;

  const CalendarLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CalendarDateSelected extends CalendarEventBase {
  final DateTime date;

  const CalendarDateSelected(this.date);

  @override
  List<Object?> get props => [date];
}

class CalendarMonthChanged extends CalendarEventBase {
  final DateTime month;

  const CalendarMonthChanged(this.month);

  @override
  List<Object?> get props => [month];
}

class CalendarTodayRequested extends CalendarEventBase {
  const CalendarTodayRequested();
}

class CalendarWeekStartToggled extends CalendarEventBase {
  const CalendarWeekStartToggled();
}

class CalendarSourceFilterChanged extends CalendarEventBase {
  final CalendarSourceFilter filter;

  const CalendarSourceFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class CalendarCourseFilterSelected extends CalendarEventBase {
  final String? courseId;

  const CalendarCourseFilterSelected(this.courseId);

  @override
  List<Object?> get props => [courseId];
}

class CalendarEventExpansionToggled extends CalendarEventBase {
  final String eventId;

  const CalendarEventExpansionToggled(this.eventId);

  @override
  List<Object?> get props => [eventId];
}

class CalendarCreateRequested extends CalendarEventBase {
  final CreatePersonalEventInput input;

  const CalendarCreateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CalendarUpdateRequested extends CalendarEventBase {
  final UpdatePersonalEventInput input;

  const CalendarUpdateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CalendarDeleteRequested extends CalendarEventBase {
  final DeletePersonalEventInput input;

  const CalendarDeleteRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CalendarUpdatedFromStream extends CalendarEventBase {
  final List<CalendarEvent> events;

  const CalendarUpdatedFromStream(this.events);

  @override
  List<Object?> get props => [events];
}

class CalendarFeedbackCleared extends CalendarEventBase {
  const CalendarFeedbackCleared();
}
