import 'package:material_ui/material_ui.dart' show IconData;

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_workspace_tab.dart';

/// Pure presentation helpers and validators for Courses UI.
class CourseUiHelper {
  const CourseUiHelper._();

  static const int maxCourseNameLength = 256;
  static const int maxCourseCodeLength = 50;
  static const int maxDescriptionLength = 2000;
  static const int maxDomainLength = 256;
  static const int maxCoverUrlLength = 500;
  static const int maxGeneratedCodeLength = 8;
  static const int maxStudentIdLength = 50;

  static final RegExp _domainRegex = RegExp(
    r'^(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$',
  );

  static String localizedRoleLabel(CourseUserRole role, AppLocalizations l10n) {
    return switch (role) {
      CourseUserRole.creator => l10n.courseRoleCreator,
      CourseUserRole.instructor => l10n.courseRoleInstructor,
      CourseUserRole.student => l10n.courseRoleStudent,
    };
  }

  static AppStatusBadgeVariant roleBadgeVariant(CourseUserRole role) {
    return switch (role) {
      CourseUserRole.creator => AppStatusBadgeVariant.info,
      CourseUserRole.instructor => AppStatusBadgeVariant.success,
      CourseUserRole.student => AppStatusBadgeVariant.neutral,
    };
  }

  static String localizedTabLabel(
    CourseWorkspaceTab tab,
    AppLocalizations l10n,
  ) {
    return switch (tab) {
      CourseWorkspaceTab.announcements => l10n.courseTabAnnouncements,
      CourseWorkspaceTab.classwork => l10n.courseTabClasswork,
      CourseWorkspaceTab.content => l10n.courseTabContent,
      CourseWorkspaceTab.people => l10n.courseTabPeople,
      CourseWorkspaceTab.calendar => l10n.courseTabCalendar,
      CourseWorkspaceTab.grades => l10n.courseTabGrades,
      CourseWorkspaceTab.attendance => l10n.courseTabAttendance,
      CourseWorkspaceTab.liveSessions => l10n.courseTabLiveSessions,
    };
  }

  static IconData tabIcon(CourseWorkspaceTab tab) {
    return switch (tab) {
      CourseWorkspaceTab.announcements => AppIcons.announcements,
      CourseWorkspaceTab.classwork => AppIcons.classwork,
      CourseWorkspaceTab.content => AppIcons.content,
      CourseWorkspaceTab.people => AppIcons.students,
      CourseWorkspaceTab.calendar => AppIcons.calendarFill,
      CourseWorkspaceTab.grades => AppIcons.grades,
      CourseWorkspaceTab.attendance => AppIcons.attendance,
      CourseWorkspaceTab.liveSessions => AppIcons.liveSessions,
    };
  }

  static bool isValidDomain(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed.length > maxDomainLength) return false;
    return _domainRegex.hasMatch(trimmed);
  }

  static bool isValidHttpUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed.length > maxCoverUrlLength) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'http' || uri.scheme == 'https');
  }

  static int? parseOptionalMaxStudents(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return ArabicNumberUtils.tryParseInt(trimmed);
  }

  static String resolveArchiveErrorMessage(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    final restriction = l10n.courseRestrictionErrorMessage(errorCode);
    if (restriction != null) return restriction;
    switch (errorCode?.trim().toUpperCase()) {
      case 'CREATOR_ONLY':
        return l10n.courseArchiveCreatorOnlyError;
      case 'COURSE_ALREADY_ARCHIVED':
        return l10n.courseAlreadyArchivedError;
      case 'COURSE_ALREADY_ACTIVE':
        return l10n.courseAlreadyActiveError;
      default:
        final trimmed = fallbackMessage?.trim();
        return (trimmed != null && trimmed.isNotEmpty)
            ? trimmed
            : l10n.unexpectedError;
    }
  }
}
