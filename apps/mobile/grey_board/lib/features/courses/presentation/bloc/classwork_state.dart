import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import 'classwork_event.dart';

enum ClassworkStatus { initial, loading, loaded, error }

enum ClassworkMutationKind {
  created,
  updated,
  deleted,
  submitted,
  submissionDeleted,
}

class ClassworkState extends Equatable {
  final ClassworkStatus status;
  final ClassworkSegment activeSegment;
  final List<CourseAssignment> assignments;
  final Map<String, StudentAssignmentSubmission?> mySubmissionsByAssignmentId;
  final Set<String> expandedIds;
  final Set<String> loadingDetailIds;
  final Set<String> loadingSubmissionIds;
  final Set<String> hydratedDetailIds;
  final Set<String> hydratedMySubmissionIds;
  final Set<String> busyAssignmentIds;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool editorSuccess;
  final bool submissionSuccess;
  final bool submissionDeleteSuccess;
  final bool accessRevoked;
  final CourseAssignment? readyToEditAssignment;
  final DateTime? editTriggerTimestamp;
  final Map<String, List<String>> editorFieldErrors;
  final MediaInputErrorCode? editorMediaErrorCode;
  final ClassworkMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const ClassworkState({
    this.status = ClassworkStatus.initial,
    this.activeSegment = ClassworkSegment.assignments,
    this.assignments = const <CourseAssignment>[],
    this.mySubmissionsByAssignmentId =
        const <String, StudentAssignmentSubmission?>{},
    this.expandedIds = const <String>{},
    this.loadingDetailIds = const <String>{},
    this.loadingSubmissionIds = const <String>{},
    this.hydratedDetailIds = const <String>{},
    this.hydratedMySubmissionIds = const <String>{},
    this.busyAssignmentIds = const <String>{},
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.editorSuccess = false,
    this.submissionSuccess = false,
    this.submissionDeleteSuccess = false,
    this.accessRevoked = false,
    this.readyToEditAssignment,
    this.editTriggerTimestamp,
    this.editorFieldErrors = const <String, List<String>>{},
    this.editorMediaErrorCode,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasVisibleContent =>
      status == ClassworkStatus.loaded || assignments.isNotEmpty;

  String? firstEditorFieldError(String key) {
    final target = key.trim().toLowerCase();
    for (final entry in editorFieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  ClassworkState copyWith({
    ClassworkStatus? status,
    ClassworkSegment? activeSegment,
    List<CourseAssignment>? assignments,
    Map<String, StudentAssignmentSubmission?>? mySubmissionsByAssignmentId,
    Set<String>? expandedIds,
    Set<String>? loadingDetailIds,
    Set<String>? loadingSubmissionIds,
    Set<String>? hydratedDetailIds,
    Set<String>? hydratedMySubmissionIds,
    Set<String>? busyAssignmentIds,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? editorSuccess,
    bool? submissionSuccess,
    bool? submissionDeleteSuccess,
    bool? accessRevoked,
    FieldUpdate<CourseAssignment?>? readyToEditAssignment,
    FieldUpdate<DateTime?>? editTriggerTimestamp,
    Map<String, List<String>>? editorFieldErrors,
    FieldUpdate<MediaInputErrorCode?>? editorMediaErrorCode,
    FieldUpdate<ClassworkMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return ClassworkState(
      status: status ?? this.status,
      activeSegment: activeSegment ?? this.activeSegment,
      assignments: assignments ?? this.assignments,
      mySubmissionsByAssignmentId:
          mySubmissionsByAssignmentId ?? this.mySubmissionsByAssignmentId,
      expandedIds: expandedIds ?? this.expandedIds,
      loadingDetailIds: loadingDetailIds ?? this.loadingDetailIds,
      loadingSubmissionIds: loadingSubmissionIds ?? this.loadingSubmissionIds,
      hydratedDetailIds: hydratedDetailIds ?? this.hydratedDetailIds,
      hydratedMySubmissionIds:
          hydratedMySubmissionIds ?? this.hydratedMySubmissionIds,
      busyAssignmentIds: busyAssignmentIds ?? this.busyAssignmentIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      editorSuccess: editorSuccess ?? this.editorSuccess,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      submissionDeleteSuccess:
          submissionDeleteSuccess ?? this.submissionDeleteSuccess,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      readyToEditAssignment: readyToEditAssignment != null
          ? readyToEditAssignment.value
          : this.readyToEditAssignment,
      editTriggerTimestamp: editTriggerTimestamp != null
          ? editTriggerTimestamp.value
          : this.editTriggerTimestamp,
      editorFieldErrors: editorFieldErrors ?? this.editorFieldErrors,
      editorMediaErrorCode: editorMediaErrorCode != null
          ? editorMediaErrorCode.value
          : this.editorMediaErrorCode,
      lastMutation: lastMutation != null
          ? lastMutation.value
          : this.lastMutation,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  ClassworkState clearedFeedback() => copyWith(
    editorSuccess: false,
    submissionSuccess: false,
    submissionDeleteSuccess: false,
    editorFieldErrors: const <String, List<String>>{},
    editorMediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
    lastMutation: const FieldUpdate<ClassworkMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    activeSegment,
    assignments,
    mySubmissionsByAssignmentId,
    expandedIds,
    loadingDetailIds,
    loadingSubmissionIds,
    hydratedDetailIds,
    hydratedMySubmissionIds,
    busyAssignmentIds,
    isRefreshing,
    isSubmitting,
    editorSuccess,
    submissionSuccess,
    submissionDeleteSuccess,
    accessRevoked,
    readyToEditAssignment,
    editTriggerTimestamp,
    editorFieldErrors,
    editorMediaErrorCode,
    lastMutation,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
