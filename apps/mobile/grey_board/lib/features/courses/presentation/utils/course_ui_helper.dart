import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_enums.dart';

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
}
