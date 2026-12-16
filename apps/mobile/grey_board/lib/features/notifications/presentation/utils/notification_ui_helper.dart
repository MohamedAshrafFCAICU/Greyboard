import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/app_notification.dart';

/// Pure presentation helpers for notification icons, tints, timestamps, and
/// course deep-link route resolution (zero cross-feature imports).
class NotificationUiHelper {
  const NotificationUiHelper._();

  static IconData iconForType(AppNotificationType type) {
    return switch (type) {
      AppNotificationType.deadlineExceededForGrading => AppIcons.grading,
      AppNotificationType.studentJoinedWaitList => AppIcons.personAdd,
      AppNotificationType.newAnnouncement => AppIcons.announcements,
      AppNotificationType.newAnnouncementComment => AppIcons.comment,
      AppNotificationType.newAssignment => AppIcons.classwork,
      AppNotificationType.newQuiz => AppIcons.quiz,
      AppNotificationType.quizLaunched => AppIcons.play,
      AppNotificationType.assignmentDeadlineReminder => AppIcons.clock,
      AppNotificationType.newContent => AppIcons.content,
      AppNotificationType.acceptedInCourse => AppIcons.checkmarkCircle,
      AppNotificationType.gradePublished => AppIcons.grades,
      AppNotificationType.externalGradeAdded => AppIcons.grades,
      AppNotificationType.gradeUpdated => AppIcons.grades,
      AppNotificationType.assignedAsInstructor => AppIcons.promoteInstructor,
      AppNotificationType.newCalendarEvent => AppIcons.calendarAdd,
      AppNotificationType.systemAnnouncement => AppIcons.systemAnnouncement,
      AppNotificationType.unknown => AppIcons.notifications,
    };
  }

  static String formatRelativeTime(DateTime createdOn, String languageCode) {
    return DateFormatter.formatSmart(createdOn, languageCode);
  }

  /// Resolves a pure route location string matching `AppRouter.courseDetailPath`
  /// and `AppRouter.courseTabPath` without importing `app_router.dart` or
  /// `features/courses/`. Returns `null` for `SystemAnnouncement` or empty IDs.
  static String? resolveRoute(AppNotification notification) {
    if (notification.isSystem) return null;
    final rawCourseId = notification.courseId.trim();
    if (rawCourseId.isEmpty ||
        rawCourseId == '00000000-0000-0000-0000-000000000000') {
      return null;
    }

    final encodedId = Uri.encodeComponent(rawCourseId);
    final base = '/courses/$encodedId';

    return switch (notification.type) {
      AppNotificationType.newAnnouncement ||
      AppNotificationType.newAnnouncementComment => '$base/announcements',
      AppNotificationType.newAssignment ||
      AppNotificationType.newQuiz ||
      AppNotificationType.quizLaunched ||
      AppNotificationType.assignmentDeadlineReminder ||
      AppNotificationType.deadlineExceededForGrading => '$base/classwork',
      AppNotificationType.newContent => '$base/content',
      AppNotificationType.studentJoinedWaitList => '$base/people',
      AppNotificationType.newCalendarEvent => '$base/calendar',
      AppNotificationType.gradePublished ||
      AppNotificationType.externalGradeAdded ||
      AppNotificationType.gradeUpdated => '$base/grades',
      AppNotificationType.acceptedInCourse ||
      AppNotificationType.assignedAsInstructor ||
      AppNotificationType.unknown => base,
      AppNotificationType.systemAnnouncement => null,
    };
  }
}
