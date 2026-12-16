import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../data/datasources/course_calendar_remote_data_source.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/course_calendar_state.dart';

/// Pure presentation permission gates, event-type label/badge mappers, and
/// localized error resolvers for Course Calendar.
class CourseCalendarUiHelper {
  const CourseCalendarUiHelper._();

  static const int maxTitleLength = 256;
  static const int maxDescriptionLength = 2000;

  static bool canManageCalendar(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static bool canModifyEvent(CourseDetail course, CourseCalendarEvent event) =>
      canManageCalendar(course) && event.isManual;

  static String localizedEventType(
    CourseCalendarEventType type,
    AppLocalizations l10n,
  ) {
    return switch (type) {
      CourseCalendarEventType.lecture => l10n.calendarTypeLecture,
      CourseCalendarEventType.lab => l10n.calendarTypeLab,
      CourseCalendarEventType.exam => l10n.calendarTypeExam,
      CourseCalendarEventType.meeting => l10n.calendarTypeMeeting,
      CourseCalendarEventType.assignment => l10n.calendarTypeAssignment,
      CourseCalendarEventType.quiz => l10n.calendarTypeQuiz,
      CourseCalendarEventType.other => l10n.calendarTypeOther,
    };
  }

  static AppStatusBadgeVariant badgeVariantForType(
    CourseCalendarEventType type,
  ) {
    return switch (type) {
      CourseCalendarEventType.lecture => AppStatusBadgeVariant.info,
      CourseCalendarEventType.lab => AppStatusBadgeVariant.success,
      CourseCalendarEventType.exam => AppStatusBadgeVariant.danger,
      CourseCalendarEventType.meeting => AppStatusBadgeVariant.neutral,
      CourseCalendarEventType.assignment => AppStatusBadgeVariant.warning,
      CourseCalendarEventType.quiz => AppStatusBadgeVariant.warning,
      CourseCalendarEventType.other => AppStatusBadgeVariant.neutral,
    };
  }

  static String resolveActionError(
    CourseCalendarState state,
    AppLocalizations l10n,
  ) {
    final code = state.actionErrorCode?.trim().toUpperCase();
    return switch (code) {
      CourseCalendarRemoteDataSourceImpl.cannotEditAutoEventCode =>
        l10n.calendarErrorCannotEditAutoEvent,
      CourseCalendarRemoteDataSourceImpl.cannotDeleteAutoEventCode =>
        l10n.calendarErrorCannotDeleteAutoEvent,
      CourseCalendarRemoteDataSourceImpl.eventDeletedCode =>
        l10n.calendarErrorEventDeleted,
      CourseCalendarRemoteDataSourceImpl.eventNotFoundCode =>
        l10n.calendarErrorEventNotFound,
      _ => state.actionError ?? l10n.unexpectedError,
    };
  }

  /// Resolves safe `footerMeta` attribution text without ever exposing raw
  /// UUIDs returned immediately by `.NET` `POST`/`PUT` endpoints.
  static String? resolveCreatedByMeta(
    String createdByUserName, {
    required AppLocalizations l10n,
    String? currentUserId,
    String? currentUserFullName,
  }) {
    final trimmed = createdByUserName.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    final normalizedUserId = currentUserId?.trim().toLowerCase();
    if (normalizedUserId != null &&
        normalizedUserId.isNotEmpty &&
        lower == normalizedUserId) {
      return l10n.calendarCreatedByYou;
    }
    final normalizedFullName = currentUserFullName?.trim().toLowerCase();
    if (normalizedFullName != null &&
        normalizedFullName.isNotEmpty &&
        lower == normalizedFullName) {
      return l10n.calendarCreatedByYou;
    }
    if (CalendarGridHelper.isUuid(trimmed)) return null;
    return l10n.calendarCreatedByLabel(trimmed);
  }
}
