import 'package:intl/intl.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../data/datasources/course_live_sessions_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';

class LiveSessionUiHelper {
  const LiveSessionUiHelper._();

  static const int maxTitleLength = 200;
  static const int maxDescriptionLength = 1000;

  static bool canManageSessions(CourseDetail course) =>
      course.isInstructorOrCreator && !course.isArchived;

  static bool canViewViolations(CourseDetail course) =>
      course.isInstructorOrCreator;

  static bool canJoinSession(CourseDetail course, CourseLiveSession session) {
    if (course.isArchived) return false;
    if (session.isEnded) return false;
    if (session.isLive) return true;
    return course.isInstructorOrCreator && session.isScheduled;
  }

  static String formatLocalDateTime(DateTime utc, String localeTag) {
    final local = utc.toLocal();
    final formatted = DateFormat.yMMMd(localeTag).add_jm().format(local);
    return '\u2066$formatted\u2069';
  }

  static String localizedStatusLabel(
    LiveSessionStatus status,
    AppLocalizations l10n,
  ) {
    return switch (status) {
      LiveSessionStatus.live => l10n.liveSessionStatusLive,
      LiveSessionStatus.scheduled => l10n.liveSessionStatusScheduled,
      LiveSessionStatus.ended => l10n.liveSessionStatusEnded,
    };
  }

  static String localizedViolationType(
    LiveSessionViolationType type,
    AppLocalizations l10n,
  ) {
    return switch (type) {
      LiveSessionViolationType.screenRecorderDetected =>
        l10n.liveSessionViolationTypeScreenRecorder,
      LiveSessionViolationType.watermarkTampered =>
        l10n.liveSessionViolationTypeWatermarkTampered,
      LiveSessionViolationType.virtualCameraDetected =>
        l10n.liveSessionViolationTypeVirtualCamera,
      LiveSessionViolationType.screenCaptureAttempt =>
        l10n.liveSessionViolationTypeScreenCapture,
      LiveSessionViolationType.devToolsOpened =>
        l10n.liveSessionViolationTypeDevTools,
      LiveSessionViolationType.unauthorizedClient =>
        l10n.liveSessionViolationTypeUnauthorizedClient,
    };
  }

  static String resolveError(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    final restriction = l10n.courseRestrictionErrorMessage(errorCode);
    if (restriction != null) return restriction;

    switch (errorCode?.trim().toUpperCase()) {
      case CourseLiveSessionsRemoteDataSourceImpl.instructorOnlyErrorCode:
        return l10n.liveSessionErrorInstructorOnly;
      case CourseLiveSessionsRemoteDataSourceImpl.sessionNotFoundErrorCode:
        return l10n.liveSessionErrorNotFound;
      case CourseLiveSessionsRemoteDataSourceImpl.sessionEndedErrorCode:
        return l10n.liveSessionErrorEnded;
      case CourseLiveSessionsRemoteDataSourceImpl.sessionNotLiveErrorCode:
        return l10n.liveSessionErrorNotLive;
      case CourseForbiddenClassifier.protectedClientRequiredCode:
        return l10n.protectedClientRequiredError;
      default:
        final trimmed = fallbackMessage?.trim();
        return (trimmed != null && trimmed.isNotEmpty)
            ? trimmed
            : l10n.unexpectedError;
    }
  }
}
