/// Pure-core notification deep-link route resolver (`0` feature imports).
///
/// Maps backend `NotificationType` enum names (case-insensitive) and numeric
/// strings (`'1'..'16'`) with a course GUID to `AppRouter` workspace paths.
class NotificationRouteResolver {
  const NotificationRouteResolver._();

  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';

  /// Resolves `(type, courseId)` to a `GoRouter` location matching
  /// `AppRouter.courseDetailPath` / `AppRouter.courseTabPath`.
  ///
  /// Returns `null` for `SystemAnnouncement` (`'12'`) or missing/zero `courseId`.
  static String? resolveRoute(String? type, String? courseId) {
    final normalizedType = type?.trim().toLowerCase() ?? '';
    if (normalizedType == 'systemannouncement' || normalizedType == '12') {
      return null;
    }

    final rawCourseId = courseId?.trim() ?? '';
    if (rawCourseId.isEmpty || rawCourseId == _emptyGuid) {
      return null;
    }

    final base = '/courses/${Uri.encodeComponent(rawCourseId)}';
    return switch (normalizedType) {
      'newannouncement' ||
      '3' ||
      'newannouncementcomment' ||
      '13' => '$base/announcements',
      'newassignment' ||
      '4' ||
      'newquiz' ||
      '5' ||
      'quizlaunched' ||
      '14' ||
      'assignmentdeadlinereminder' ||
      '6' ||
      'deadlineexceededforgrading' ||
      '1' => '$base/classwork',
      'newcontent' || '7' => '$base/content',
      'studentjoinedwaitlist' || '2' => '$base/people',
      'newcalendarevent' || '15' => '$base/calendar',
      'gradepublished' ||
      '9' ||
      'externalgradeadded' ||
      '10' ||
      'gradeupdated' ||
      '16' => '$base/grades',
      'acceptedincourse' || '8' || 'assignedasinstructor' || '11' || _ => base,
    };
  }
}
