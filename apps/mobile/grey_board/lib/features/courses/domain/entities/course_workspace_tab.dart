import 'course_enums.dart';

/// Workspace tabs inside `/courses/:courseId`.
enum CourseWorkspaceTab {
  announcements,
  classwork,
  content,
  people,
  calendar,
  grades,
  attendance,
  liveSessions;

  String get routeSegment =>
      this == CourseWorkspaceTab.liveSessions ? 'live-sessions' : name;

  bool isVisibleFor(CourseUserRole? role) {
    if (this == CourseWorkspaceTab.people) {
      return role == CourseUserRole.creator ||
          role == CourseUserRole.instructor;
    }
    return true;
  }

  static List<CourseWorkspaceTab> visibleTabsFor(CourseUserRole? role) {
    return values
        .where((tab) => tab.isVisibleFor(role))
        .toList(growable: false);
  }

  static CourseWorkspaceTab fromRouteSegment(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'live-sessions' || normalized == 'livesessions') {
      return CourseWorkspaceTab.liveSessions;
    }
    for (final tab in values) {
      if (tab.name.toLowerCase() == normalized) return tab;
    }
    return CourseWorkspaceTab.announcements;
  }

  static CourseWorkspaceTab resolveTabForRole(
    CourseWorkspaceTab tab,
    CourseUserRole? role,
  ) {
    return tab.isVisibleFor(role) ? tab : CourseWorkspaceTab.announcements;
  }
}
