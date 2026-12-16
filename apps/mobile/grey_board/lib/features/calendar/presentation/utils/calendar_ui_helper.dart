import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../data/datasources/calendar_remote_data_source.dart';
import '../../domain/entities/calendar_event.dart';
import '../bloc/calendar_state.dart';

/// Pure presentation color presets, badge resolvers, and localized error helpers
/// for the Global Aggregated & Personal Calendar.
class CalendarUiHelper {
  const CalendarUiHelper._();

  static const int maxTitleLength = 256;
  static const int maxDescriptionLength = 2000;

  /// Matches the web Personal Calendar color swatch presets.
  static const List<String> colorPresets = <String>[
    '#3b82f6',
    '#10b981',
    '#f59e0b',
    '#ef4444',
    '#8b5cf6',
    '#ec4899',
    '#06b6d4',
    '#84cc16',
  ];

  static String localizedCourseEventType(
    CalendarCourseEventType type,
    AppLocalizations l10n,
  ) {
    return switch (type) {
      CalendarCourseEventType.lecture => l10n.calendarTypeLecture,
      CalendarCourseEventType.lab => l10n.calendarTypeLab,
      CalendarCourseEventType.exam => l10n.calendarTypeExam,
      CalendarCourseEventType.meeting => l10n.calendarTypeMeeting,
      CalendarCourseEventType.assignment => l10n.calendarTypeAssignment,
      CalendarCourseEventType.quiz => l10n.calendarTypeQuiz,
      CalendarCourseEventType.other => l10n.calendarTypeOther,
    };
  }

  static AppStatusBadgeVariant badgeVariantForCourseType(
    CalendarCourseEventType type,
  ) {
    return switch (type) {
      CalendarCourseEventType.lecture => AppStatusBadgeVariant.info,
      CalendarCourseEventType.lab => AppStatusBadgeVariant.success,
      CalendarCourseEventType.exam => AppStatusBadgeVariant.danger,
      CalendarCourseEventType.meeting => AppStatusBadgeVariant.neutral,
      CalendarCourseEventType.assignment => AppStatusBadgeVariant.warning,
      CalendarCourseEventType.quiz => AppStatusBadgeVariant.warning,
      CalendarCourseEventType.other => AppStatusBadgeVariant.neutral,
    };
  }

  static String resolveActionError(CalendarState state, AppLocalizations l10n) {
    final code = state.actionErrorCode?.trim().toUpperCase();
    return switch (code) {
      CalendarRemoteDataSourceImpl.eventDeletedCode =>
        l10n.calendarErrorEventDeleted,
      CalendarRemoteDataSourceImpl.eventNotFoundCode =>
        l10n.calendarErrorEventNotFound,
      _ => state.actionError ?? l10n.unexpectedError,
    };
  }
}
