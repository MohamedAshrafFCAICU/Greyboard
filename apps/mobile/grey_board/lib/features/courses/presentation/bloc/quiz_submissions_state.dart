import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/quiz_submission.dart';
import 'quiz_submissions_event.dart';

enum QuizSubmissionsStatus { initial, loading, loaded, error }

class QuizSubmissionsState extends Equatable {
  final QuizSubmissionsStatus status;
  final CourseDetail? course;
  final CourseQuiz? quiz;
  final List<QuizSubmissionListItem> submissions;
  final String searchQuery;
  final QuizSubmissionFilter filter;
  final QuizSubmissionDetail? selectedDetail;
  final bool isLoadingDetail;
  final String? detailError;
  final Set<String> savingAnswerIds;
  final bool answerGradeSaveSuccess;
  final bool isSavingOverallGrade;
  final bool overallGradeSaveSuccess;
  final CheatingDetectionReport? cheatingReport;
  final bool isLoadingReport;
  final bool reportNotReady;
  final String? reportError;
  final List<ViolationCaptureItem> violationCaptures;
  final bool isLoadingCaptures;
  final Map<String, Uint8List> captureBytesByFileName;
  final Set<String> loadingCaptureFiles;
  final Set<String> failedCaptureFiles;
  final Set<String> busySubmissionIds;
  final bool isRefreshing;
  final bool isPublishing;
  final bool publishSuccess;
  final bool nonInstructorForbidden;
  final bool accessRevoked;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const QuizSubmissionsState({
    this.status = QuizSubmissionsStatus.initial,
    this.course,
    this.quiz,
    this.submissions = const <QuizSubmissionListItem>[],
    this.searchQuery = '',
    this.filter = QuizSubmissionFilter.all,
    this.selectedDetail,
    this.isLoadingDetail = false,
    this.detailError,
    this.savingAnswerIds = const <String>{},
    this.answerGradeSaveSuccess = false,
    this.isSavingOverallGrade = false,
    this.overallGradeSaveSuccess = false,
    this.cheatingReport,
    this.isLoadingReport = false,
    this.reportNotReady = false,
    this.reportError,
    this.violationCaptures = const <ViolationCaptureItem>[],
    this.isLoadingCaptures = false,
    this.captureBytesByFileName = const <String, Uint8List>{},
    this.loadingCaptureFiles = const <String>{},
    this.failedCaptureFiles = const <String>{},
    this.busySubmissionIds = const <String>{},
    this.isRefreshing = false,
    this.isPublishing = false,
    this.publishSuccess = false,
    this.nonInstructorForbidden = false,
    this.accessRevoked = false,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasLoadedList =>
      status == QuizSubmissionsStatus.loaded || submissions.isNotEmpty;

  bool get isPublished => quiz?.isPublished ?? false;

  bool get canMutate =>
      course != null && !course!.isArchived && course!.isInstructorOrCreator;

  bool get canGrade => canMutate;

  bool get canPublish => canMutate && !isPublished;

  int get submittedCount => submissions.length;

  int get gradedCount => submissions.where((s) => s.isGraded).length;

  int get pendingCount => submissions.length - gradedCount;

  List<QuizSubmissionListItem> get filteredSubmissions {
    final q = searchQuery.trim().toLowerCase();
    return submissions
        .where((s) {
          final matchesFilter = switch (filter) {
            QuizSubmissionFilter.all => true,
            QuizSubmissionFilter.graded => s.isGraded,
            QuizSubmissionFilter.pending => !s.isGraded,
          };
          if (!matchesFilter) return false;
          if (q.isEmpty) return true;
          final nameMatch = s.studentFullName.toLowerCase().contains(q);
          final idMatch =
              s.studentIdInCourse?.toLowerCase().contains(q) ?? false;
          return nameMatch || idMatch;
        })
        .toList(growable: false);
  }

  QuizSubmissionsState copyWith({
    QuizSubmissionsStatus? status,
    FieldUpdate<CourseDetail?>? course,
    FieldUpdate<CourseQuiz?>? quiz,
    List<QuizSubmissionListItem>? submissions,
    String? searchQuery,
    QuizSubmissionFilter? filter,
    FieldUpdate<QuizSubmissionDetail?>? selectedDetail,
    bool? isLoadingDetail,
    FieldUpdate<String?>? detailError,
    Set<String>? savingAnswerIds,
    bool? answerGradeSaveSuccess,
    bool? isSavingOverallGrade,
    bool? overallGradeSaveSuccess,
    FieldUpdate<CheatingDetectionReport?>? cheatingReport,
    bool? isLoadingReport,
    bool? reportNotReady,
    FieldUpdate<String?>? reportError,
    List<ViolationCaptureItem>? violationCaptures,
    bool? isLoadingCaptures,
    Map<String, Uint8List>? captureBytesByFileName,
    Set<String>? loadingCaptureFiles,
    Set<String>? failedCaptureFiles,
    Set<String>? busySubmissionIds,
    bool? isRefreshing,
    bool? isPublishing,
    bool? publishSuccess,
    bool? nonInstructorForbidden,
    bool? accessRevoked,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) => QuizSubmissionsState(
    status: status ?? this.status,
    course: course != null ? course.value : this.course,
    quiz: quiz != null ? quiz.value : this.quiz,
    submissions: submissions ?? this.submissions,
    searchQuery: searchQuery ?? this.searchQuery,
    filter: filter ?? this.filter,
    selectedDetail: selectedDetail != null
        ? selectedDetail.value
        : this.selectedDetail,
    isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
    detailError: detailError != null ? detailError.value : this.detailError,
    savingAnswerIds: savingAnswerIds ?? this.savingAnswerIds,
    answerGradeSaveSuccess:
        answerGradeSaveSuccess ?? this.answerGradeSaveSuccess,
    isSavingOverallGrade: isSavingOverallGrade ?? this.isSavingOverallGrade,
    overallGradeSaveSuccess:
        overallGradeSaveSuccess ?? this.overallGradeSaveSuccess,
    cheatingReport: cheatingReport != null
        ? cheatingReport.value
        : this.cheatingReport,
    isLoadingReport: isLoadingReport ?? this.isLoadingReport,
    reportNotReady: reportNotReady ?? this.reportNotReady,
    reportError: reportError != null ? reportError.value : this.reportError,
    violationCaptures: violationCaptures ?? this.violationCaptures,
    isLoadingCaptures: isLoadingCaptures ?? this.isLoadingCaptures,
    captureBytesByFileName:
        captureBytesByFileName ?? this.captureBytesByFileName,
    loadingCaptureFiles: loadingCaptureFiles ?? this.loadingCaptureFiles,
    failedCaptureFiles: failedCaptureFiles ?? this.failedCaptureFiles,
    busySubmissionIds: busySubmissionIds ?? this.busySubmissionIds,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    isPublishing: isPublishing ?? this.isPublishing,
    publishSuccess: publishSuccess ?? this.publishSuccess,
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

  QuizSubmissionsState clearedFeedback() => copyWith(
    answerGradeSaveSuccess: false,
    overallGradeSaveSuccess: false,
    publishSuccess: false,
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    course,
    quiz,
    submissions,
    searchQuery,
    filter,
    selectedDetail,
    isLoadingDetail,
    detailError,
    savingAnswerIds,
    answerGradeSaveSuccess,
    isSavingOverallGrade,
    overallGradeSaveSuccess,
    cheatingReport,
    isLoadingReport,
    reportNotReady,
    reportError,
    violationCaptures,
    isLoadingCaptures,
    captureBytesByFileName,
    loadingCaptureFiles,
    failedCaptureFiles,
    busySubmissionIds,
    isRefreshing,
    isPublishing,
    publishSuccess,
    nonInstructorForbidden,
    accessRevoked,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
