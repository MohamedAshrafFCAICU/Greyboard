import 'package:equatable/equatable.dart';

import 'calendar_event.dart';

/// Top-level event source filter for the Global Calendar view.
enum CalendarSourceFilter { all, personal, courses }

/// Lightweight course filter option derived dynamically from aggregated course events.
class CalendarCourseOption extends Equatable {
  final String courseId;
  final String courseName;

  const CalendarCourseOption({
    required this.courseId,
    required this.courseName,
  });

  @override
  List<Object?> get props => [courseId, courseName];
}

/// Extracts distinct sorted course filter options from [events] without extra HTTP calls.
List<CalendarCourseOption> extractCalendarCourseOptions(
  Iterable<CalendarEvent> events,
) {
  final map = <String, String>{};
  for (final event in events) {
    if (!event.isCourse) continue;
    final id = event.courseId?.trim() ?? '';
    final name = event.courseName?.trim() ?? '';
    if (id.isEmpty || name.isEmpty) continue;
    map.putIfAbsent(id, () => name);
  }
  final options = map.entries
      .map(
        (entry) =>
            CalendarCourseOption(courseId: entry.key, courseName: entry.value),
      )
      .toList();
  options.sort(
    (a, b) => a.courseName.toLowerCase().compareTo(b.courseName.toLowerCase()),
  );
  return List<CalendarCourseOption>.unmodifiable(options);
}

/// Applies [sourceFilter] and optional [selectedCourseId] cleanly to [events].
List<CalendarEvent> filterCalendarEvents(
  Iterable<CalendarEvent> events, {
  required CalendarSourceFilter sourceFilter,
  String? selectedCourseId,
}) {
  final courseFilter = selectedCourseId?.trim();
  return events
      .where((event) {
        switch (sourceFilter) {
          case CalendarSourceFilter.personal:
            return event.isPersonal;
          case CalendarSourceFilter.courses:
            if (!event.isCourse) return false;
            if (courseFilter != null && courseFilter.isNotEmpty) {
              return event.courseId == courseFilter;
            }
            return true;
          case CalendarSourceFilter.all:
            if (courseFilter != null && courseFilter.isNotEmpty) {
              return event.isCourse && event.courseId == courseFilter;
            }
            return true;
        }
      })
      .toList(growable: false);
}
