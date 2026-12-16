import 'package:intl/intl.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../data/datasources/course_assignments_remote_data_source.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/classwork_state.dart';

/// Pure presentation helpers, validation limits, and permission checks for
/// Course Classwork (Part A1: Assignments & Student Submissions).
class ClassworkUiHelper {
  const ClassworkUiHelper._();

  static const int maxTitleLength = 256;
  static const int maxInstructionsLength = 5000;

  static bool canManageAssignments(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static bool isStudentView(CourseDetail course) =>
      !course.isInstructorOrCreator;

  static bool canSubmitAssignment(
    CourseDetail course,
    CourseAssignment assignment,
    StudentAssignmentSubmission? submission, {
    DateTime? nowUtc,
  }) {
    if (course.isArchived || !isStudentView(course)) return false;
    if (submission != null && submission.isSubmitted) return false;
    final effectiveNow = (nowUtc ?? DateTime.now()).toUtc();
    if (!assignment.isPastDueAt(effectiveNow)) return true;
    return assignment.allowLateSubmission &&
        assignment.isWithinLateWindowAt(effectiveNow);
  }

  static bool canDeleteSubmission(
    CourseDetail course,
    CourseAssignment assignment,
    StudentAssignmentSubmission? submission, {
    DateTime? nowUtc,
  }) {
    if (course.isArchived || !isStudentView(course)) return false;
    if (submission == null || !submission.isSubmitted || submission.isGraded) {
      return false;
    }
    final effectiveNow = (nowUtc ?? DateTime.now()).toUtc();
    if (!assignment.isPastDueAt(effectiveNow)) return true;
    return assignment.allowLateSubmission &&
        assignment.isWithinLateWindowAt(effectiveNow);
  }

  static String formatDueDateTime(DateTime utcDate, String locale) {
    final local = utcDate.toLocal();
    return DateFormat('MMM d, y · h:mm a', locale).format(local);
  }

  static String formatNumericValue(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    final fixed = value.toStringAsFixed(2);
    return fixed.endsWith('0') ? fixed.substring(0, fixed.length - 1) : fixed;
  }

  static String? mutationSuccessToast(
    ClassworkMutationKind? kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    ClassworkMutationKind.created => l10n.classworkAssignmentCreatedToast,
    ClassworkMutationKind.updated => l10n.classworkAssignmentUpdatedToast,
    ClassworkMutationKind.deleted => l10n.classworkAssignmentDeletedToast,
    ClassworkMutationKind.submitted => l10n.classworkSubmittedToast,
    ClassworkMutationKind.submissionDeleted =>
      l10n.classworkSubmissionDeletedToast,
    null => null,
  };

  static String resolveError(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    switch (errorCode?.trim().toUpperCase()) {
      case CourseAssignmentsRemoteDataSourceImpl.assignmentDeletedErrorCode:
        return l10n.classworkErrorAssignmentDeleted;
      case CourseAssignmentsRemoteDataSourceImpl.duplicateSubmissionErrorCode:
        return l10n.classworkErrorDuplicateSubmission;
      case CourseAssignmentsRemoteDataSourceImpl.submissionClosedErrorCode:
        return l10n.classworkErrorSubmissionClosed;
      case CourseAssignmentsRemoteDataSourceImpl.latePeriodExpiredErrorCode:
        return l10n.classworkErrorLatePeriodExpired;
      case CourseAssignmentsRemoteDataSourceImpl.submissionGradedErrorCode:
        return l10n.classworkErrorSubmissionGraded;
      case CourseAssignmentsRemoteDataSourceImpl.deletionNotAllowedErrorCode:
        return l10n.classworkErrorDeletionNotAllowed;
      case CourseAssignmentsRemoteDataSourceImpl.deadlineNotPassedErrorCode:
        return l10n.classworkErrorDeadlineNotPassed;
      case CourseAssignmentsRemoteDataSourceImpl.scoreExceedsMaxErrorCode:
        return l10n.classworkErrorScoreExceedsMax;
      case CourseAssignmentsRemoteDataSourceImpl.alreadyPublishedErrorCode:
        return l10n.classworkGradesAlreadyPublishedToast;
      case CourseAssignmentsRemoteDataSourceImpl.gradeItemMissingErrorCode:
        return l10n.classworkErrorGradeItemMissing;
      case CourseAssignmentsRemoteDataSourceImpl
          .plagiarismReportNotReadyErrorCode:
        return l10n.classworkReportNotReadyMessage;
      case CourseAssignmentsRemoteDataSourceImpl.instructorOnlyErrorCode:
        return l10n.classworkErrorInstructorOnly;
      default:
        final trimmed = fallbackMessage?.trim() ?? '';
        return trimmed.isNotEmpty ? trimmed : l10n.unexpectedError;
    }
  }
}
