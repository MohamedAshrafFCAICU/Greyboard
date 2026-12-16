import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_quiz.dart';

enum CourseQuizzesStatus { initial, loading, loaded, error }

enum CourseQuizMutationKind { created, updated, deleted }

class CourseQuizzesState extends Equatable {
  final CourseQuizzesStatus status;
  final List<CourseQuiz> quizzes;
  final Set<String> expandedIds;
  final Set<String> busyQuizIds;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool editorSuccess;
  final bool accessRevoked;
  final QuizDetail? readyToEditQuiz;
  final DateTime? editTriggerTimestamp;
  final QuizDetail? refreshedQuizDetail;
  final DateTime? refreshedTriggerTimestamp;
  final QuizDetail? reviewQuizDetail;
  final DateTime? reviewTriggerTimestamp;
  final bool answersNotEnabledNotice;
  final Map<String, List<String>> editorFieldErrors;
  final MediaInputErrorCode? editorMediaErrorCode;
  final CourseQuizMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const CourseQuizzesState({
    this.status = CourseQuizzesStatus.initial,
    this.quizzes = const <CourseQuiz>[],
    this.expandedIds = const <String>{},
    this.busyQuizIds = const <String>{},
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.editorSuccess = false,
    this.accessRevoked = false,
    this.readyToEditQuiz,
    this.editTriggerTimestamp,
    this.refreshedQuizDetail,
    this.refreshedTriggerTimestamp,
    this.reviewQuizDetail,
    this.reviewTriggerTimestamp,
    this.answersNotEnabledNotice = false,
    this.editorFieldErrors = const <String, List<String>>{},
    this.editorMediaErrorCode,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasVisibleContent =>
      status == CourseQuizzesStatus.loaded || quizzes.isNotEmpty;

  String? firstEditorFieldError(String key) {
    final target = key.trim().toLowerCase();
    for (final entry in editorFieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  CourseQuizzesState clearedFeedback() => copyWith(
    isSubmitting: false,
    editorSuccess: false,
    answersNotEnabledNotice: false,
    editorFieldErrors: const <String, List<String>>{},
    editorMediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
    lastMutation: const FieldUpdate<CourseQuizMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CourseQuizzesState copyWith({
    CourseQuizzesStatus? status,
    List<CourseQuiz>? quizzes,
    Set<String>? expandedIds,
    Set<String>? busyQuizIds,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? editorSuccess,
    bool? accessRevoked,
    FieldUpdate<QuizDetail?>? readyToEditQuiz,
    FieldUpdate<DateTime?>? editTriggerTimestamp,
    FieldUpdate<QuizDetail?>? refreshedQuizDetail,
    FieldUpdate<DateTime?>? refreshedTriggerTimestamp,
    FieldUpdate<QuizDetail?>? reviewQuizDetail,
    FieldUpdate<DateTime?>? reviewTriggerTimestamp,
    bool? answersNotEnabledNotice,
    Map<String, List<String>>? editorFieldErrors,
    FieldUpdate<MediaInputErrorCode?>? editorMediaErrorCode,
    FieldUpdate<CourseQuizMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CourseQuizzesState(
      status: status ?? this.status,
      quizzes: quizzes ?? this.quizzes,
      expandedIds: expandedIds ?? this.expandedIds,
      busyQuizIds: busyQuizIds ?? this.busyQuizIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      editorSuccess: editorSuccess ?? this.editorSuccess,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      readyToEditQuiz: readyToEditQuiz != null
          ? readyToEditQuiz.value
          : this.readyToEditQuiz,
      editTriggerTimestamp: editTriggerTimestamp != null
          ? editTriggerTimestamp.value
          : this.editTriggerTimestamp,
      refreshedQuizDetail: refreshedQuizDetail != null
          ? refreshedQuizDetail.value
          : this.refreshedQuizDetail,
      refreshedTriggerTimestamp: refreshedTriggerTimestamp != null
          ? refreshedTriggerTimestamp.value
          : this.refreshedTriggerTimestamp,
      reviewQuizDetail: reviewQuizDetail != null
          ? reviewQuizDetail.value
          : this.reviewQuizDetail,
      reviewTriggerTimestamp: reviewTriggerTimestamp != null
          ? reviewTriggerTimestamp.value
          : this.reviewTriggerTimestamp,
      answersNotEnabledNotice:
          answersNotEnabledNotice ?? this.answersNotEnabledNotice,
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

  @override
  List<Object?> get props => [
    status,
    quizzes,
    expandedIds,
    busyQuizIds,
    isRefreshing,
    isSubmitting,
    editorSuccess,
    accessRevoked,
    readyToEditQuiz,
    editTriggerTimestamp,
    refreshedQuizDetail,
    refreshedTriggerTimestamp,
    reviewQuizDetail,
    reviewTriggerTimestamp,
    answersNotEnabledNotice,
    editorFieldErrors,
    editorMediaErrorCode,
    lastMutation,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
