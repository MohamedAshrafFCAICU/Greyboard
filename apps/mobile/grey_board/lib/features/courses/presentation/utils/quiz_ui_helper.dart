import 'package:intl/intl.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../data/datasources/course_quizzes_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../bloc/course_quizzes_state.dart';

/// Pure presentation helpers, validation limits, and permission checks for
/// Course Quizzes (Classwork Part B).
class QuizUiHelper {
  const QuizUiHelper._();

  static const int maxTitleLength = 256;
  static const int maxDescriptionLength = 2000;

  static bool canManageQuizzes(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static bool isStudentView(CourseDetail course) =>
      !course.isInstructorOrCreator;

  static String formatStartDateTime(DateTime utcDate, String locale) {
    final local = utcDate.toLocal();
    return DateFormat('MMM d, y · h:mm a', locale).format(local);
  }

  static String formatEndTime(DateTime utcDate, String locale) {
    return DateFormat.jm(locale).format(utcDate.toLocal());
  }

  static String formatCountdown(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = clamped ~/ 3600;
    final mins = (clamped % 3600) ~/ 60;
    final secs = clamped % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  static String formatNumericValue(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    final fixed = value.toStringAsFixed(2);
    return fixed.endsWith('0') ? fixed.substring(0, fixed.length - 1) : fixed;
  }

  static QuizType deriveQuizType(Iterable<QuizQuestionType> types) {
    var hasMcq = false;
    var hasWritten = false;
    for (final t in types) {
      if (t == QuizQuestionType.mcq) {
        hasMcq = true;
      } else {
        hasWritten = true;
      }
      if (hasMcq && hasWritten) return QuizType.both;
    }
    if (hasWritten && !hasMcq) return QuizType.writtenOnly;
    return QuizType.mcqOnly;
  }

  static String quizTypeLabel(QuizType type, AppLocalizations l10n) =>
      switch (type) {
        QuizType.mcqOnly => l10n.classworkQuizTypeMcqOnly,
        QuizType.writtenOnly => l10n.classworkQuizTypeWrittenOnly,
        QuizType.both => l10n.classworkQuizTypeBoth,
      };

  static String? mutationSuccessToast(
    CourseQuizMutationKind? kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    CourseQuizMutationKind.created => l10n.classworkQuizCreatedToast,
    CourseQuizMutationKind.updated => l10n.classworkQuizUpdatedToast,
    CourseQuizMutationKind.deleted => l10n.classworkQuizDeletedToast,
    null => null,
  };

  static String resolveError(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    switch (errorCode?.trim().toUpperCase()) {
      case CourseQuizzesRemoteDataSourceImpl
          .cheatDetectionChangeNotAllowedErrorCode:
        return l10n.classworkQuizErrorCheatDetectionChange;
      case CourseQuizzesRemoteDataSourceImpl.quizNotActiveErrorCode:
        return l10n.classworkQuizErrorNotActive;
      case CourseQuizzesRemoteDataSourceImpl.quizDeletedErrorCode:
        return l10n.classworkQuizErrorDeleted;
      case CourseQuizzesRemoteDataSourceImpl.instructorOnlyErrorCode:
        return l10n.classworkQuizErrorInstructorOnly;
      case CourseQuizzesRemoteDataSourceImpl.quizEndedErrorCode:
        return l10n.classworkQuizErrorEnded;
      case CourseQuizzesRemoteDataSourceImpl.quizNotLaunchedErrorCode:
        return l10n.classworkQuizErrorNotLaunched;
      case CourseQuizzesRemoteDataSourceImpl.alreadySubmittedErrorCode:
        return l10n.classworkQuizErrorAlreadySubmitted;
      case CourseQuizzesRemoteDataSourceImpl.quizNotAvailableErrorCode:
        return l10n.classworkQuizErrorNotAvailable;
      case CourseQuizzesRemoteDataSourceImpl.scoreExceedsPointsErrorCode:
        return l10n.classworkQuizErrorScoreExceedsPoints;
      case CourseQuizzesRemoteDataSourceImpl.scoreExceedsTotalPointsErrorCode:
        return l10n.classworkQuizErrorScoreExceedsTotal;
      case CourseQuizzesRemoteDataSourceImpl.alreadyPublishedErrorCode:
        return l10n.classworkGradesAlreadyPublishedToast;
      case CourseQuizzesRemoteDataSourceImpl.gradeItemMissingErrorCode:
        return l10n.classworkQuizErrorGradeItemMissing;
      case CourseQuizzesRemoteDataSourceImpl.quizHasSubmissionsErrorCode:
        return l10n.classworkQuizErrorHasSubmissions;
      case CourseQuizzesRemoteDataSourceImpl.quizAlreadyPublishedErrorCode:
        return l10n.classworkQuizErrorAlreadyPublished;
      default:
        final trimmed = fallbackMessage?.trim() ?? '';
        return trimmed.isNotEmpty ? trimmed : l10n.unexpectedError;
    }
  }
}
