import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import 'assignment_submissions_event.dart';

enum AssignmentSubmissionsStatus { initial, loading, loaded, error }

class AssignmentSubmissionsState extends Equatable {
  final AssignmentSubmissionsStatus status;
  final CourseDetail? course;
  final CourseAssignment? assignment;
  final List<AssignmentSubmissionListItem> submissions;
  final String searchQuery;
  final SubmissionFilter filter;
  final InstructorSubmissionDetail? selectedDetail;
  final bool isLoadingDetail;
  final String? detailError;
  final PlagiarismReport? plagiarismReport;
  final bool isLoadingReport;
  final bool reportNotReady;
  final String? reportError;
  final Set<String> busySubmissionIds;
  final bool isRefreshing;
  final bool isSavingGrade;
  final bool gradeSaveSuccess;
  final bool isPublishing;
  final bool publishSuccess;
  final bool isUpdatingPlagiarism;
  final bool plagiarismStatusUpdated;
  final bool nonInstructorForbidden;
  final bool accessRevoked;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const AssignmentSubmissionsState({
    this.status = AssignmentSubmissionsStatus.initial,
    this.course,
    this.assignment,
    this.submissions = const <AssignmentSubmissionListItem>[],
    this.searchQuery = '',
    this.filter = SubmissionFilter.all,
    this.selectedDetail,
    this.isLoadingDetail = false,
    this.detailError,
    this.plagiarismReport,
    this.isLoadingReport = false,
    this.reportNotReady = false,
    this.reportError,
    this.busySubmissionIds = const <String>{},
    this.isRefreshing = false,
    this.isSavingGrade = false,
    this.gradeSaveSuccess = false,
    this.isPublishing = false,
    this.publishSuccess = false,
    this.isUpdatingPlagiarism = false,
    this.plagiarismStatusUpdated = false,
    this.nonInstructorForbidden = false,
    this.accessRevoked = false,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasLoadedList =>
      status == AssignmentSubmissionsStatus.loaded || submissions.isNotEmpty;

  bool get isDeadlinePassed {
    final target = assignment;
    if (target == null) return false;
    return !DateTime.now().toUtc().isBefore(target.dueDate);
  }

  bool get isPublished => assignment?.isPublishedLocally ?? false;

  bool get canMutate =>
      course != null && !course!.isArchived && course!.isInstructorOrCreator;

  bool get canGrade => canMutate;

  bool get canPublish => canMutate && isDeadlinePassed;

  int get submittedCount => submissions.length;

  int get gradedCount => submissions.where((s) => s.isGraded).length;

  int get pendingCount => submissions.length - gradedCount;

  bool get showFlaggedFilter =>
      (assignment?.checkPlagiarism ?? false) ||
      submissions.any((s) => s.isCheated);

  List<AssignmentSubmissionListItem> get filteredSubmissions {
    final q = searchQuery.trim().toLowerCase();
    return submissions
        .where((s) {
          final matchesFilter = switch (filter) {
            SubmissionFilter.all => true,
            SubmissionFilter.graded => s.isGraded,
            SubmissionFilter.pending => !s.isGraded,
            SubmissionFilter.flagged => s.isCheated,
          };
          if (!matchesFilter) return false;
          if (q.isEmpty) return true;
          final nameMatch = s.studentName.toLowerCase().contains(q);
          final idMatch =
              s.studentIdInCourse?.toLowerCase().contains(q) ?? false;
          return nameMatch || idMatch;
        })
        .toList(growable: false);
  }

  AssignmentSubmissionsState copyWith({
    AssignmentSubmissionsStatus? status,
    FieldUpdate<CourseDetail?>? course,
    FieldUpdate<CourseAssignment?>? assignment,
    List<AssignmentSubmissionListItem>? submissions,
    String? searchQuery,
    SubmissionFilter? filter,
    FieldUpdate<InstructorSubmissionDetail?>? selectedDetail,
    bool? isLoadingDetail,
    FieldUpdate<String?>? detailError,
    FieldUpdate<PlagiarismReport?>? plagiarismReport,
    bool? isLoadingReport,
    bool? reportNotReady,
    FieldUpdate<String?>? reportError,
    Set<String>? busySubmissionIds,
    bool? isRefreshing,
    bool? isSavingGrade,
    bool? gradeSaveSuccess,
    bool? isPublishing,
    bool? publishSuccess,
    bool? isUpdatingPlagiarism,
    bool? plagiarismStatusUpdated,
    bool? nonInstructorForbidden,
    bool? accessRevoked,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) => AssignmentSubmissionsState(
    status: status ?? this.status,
    course: course != null ? course.value : this.course,
    assignment: assignment != null ? assignment.value : this.assignment,
    submissions: submissions ?? this.submissions,
    searchQuery: searchQuery ?? this.searchQuery,
    filter: filter ?? this.filter,
    selectedDetail: selectedDetail != null
        ? selectedDetail.value
        : this.selectedDetail,
    isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
    detailError: detailError != null ? detailError.value : this.detailError,
    plagiarismReport: plagiarismReport != null
        ? plagiarismReport.value
        : this.plagiarismReport,
    isLoadingReport: isLoadingReport ?? this.isLoadingReport,
    reportNotReady: reportNotReady ?? this.reportNotReady,
    reportError: reportError != null ? reportError.value : this.reportError,
    busySubmissionIds: busySubmissionIds ?? this.busySubmissionIds,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isSavingGrade: isSavingGrade ?? this.isSavingGrade,
    gradeSaveSuccess: gradeSaveSuccess ?? this.gradeSaveSuccess,
    isPublishing: isPublishing ?? this.isPublishing,
    publishSuccess: publishSuccess ?? this.publishSuccess,
    isUpdatingPlagiarism: isUpdatingPlagiarism ?? this.isUpdatingPlagiarism,
    plagiarismStatusUpdated:
        plagiarismStatusUpdated ?? this.plagiarismStatusUpdated,
    nonInstructorForbidden:
        nonInstructorForbidden ?? this.nonInstructorForbidden,
    accessRevoked: accessRevoked ?? this.accessRevoked,
    actionError: actionError != null ? actionError.value : this.actionError,
    actionErrorCode: actionErrorCode != null
        ? actionErrorCode.value
        : this.actionErrorCode,
    actionTimestamp: actionTimestamp != null
        ? actionTimestamp.value
        : this.actionTimestamp,
  );

  AssignmentSubmissionsState clearedFeedback() => copyWith(
    gradeSaveSuccess: false,
    publishSuccess: false,
    plagiarismStatusUpdated: false,
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    course,
    assignment,
    submissions,
    searchQuery,
    filter,
    selectedDetail,
    isLoadingDetail,
    detailError,
    plagiarismReport,
    isLoadingReport,
    reportNotReady,
    reportError,
    busySubmissionIds,
    isRefreshing,
    isSavingGrade,
    gradeSaveSuccess,
    isPublishing,
    publishSuccess,
    isUpdatingPlagiarism,
    plagiarismStatusUpdated,
    nonInstructorForbidden,
    accessRevoked,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
