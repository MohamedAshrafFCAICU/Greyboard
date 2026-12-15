import 'course_enums.dart';

/// Workspace tabs inside `/courses/:courseId`.
enum CourseWorkspaceTab {
  announcements,
  classwork,
  content,
  people,
  calendar,
  grades,
  attendance;

  String get routeSegment => name;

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
    for (final tab in values) {
      if (tab.name == normalized) return tab;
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
