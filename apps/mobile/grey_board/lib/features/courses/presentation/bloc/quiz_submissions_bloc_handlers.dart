part of 'quiz_submissions_bloc.dart';

extension _QuizSubmissionsHandlers on QuizSubmissionsBloc {
  Future<void> _handleDetailRequested(
    QuizSubmissionDetailRequested event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final cached = !event.forceRefresh
        ? quizzesRepository.getCachedQuizSubmissionDetailSync(
            courseId,
            quizId,
            event.submissionId,
          )
        : null;
    if (cached != null) {
      emit(
        state.copyWith(
          isLoadingDetail: false,
          selectedDetail: FieldUpdate<QuizSubmissionDetail?>(cached),
          detailError: const FieldUpdate<String?>(null),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isLoadingDetail: true,
        selectedDetail: const FieldUpdate<QuizSubmissionDetail?>(null),
        detailError: const FieldUpdate<String?>(null),
      ),
    );
    final result = await getQuizSubmissionDetailUseCase(
      courseId,
      quizId,
      event.submissionId,
      forceRefresh: event.forceRefresh,
    );
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          _emitRevoked(emit, failure.message);
          return;
        }
        emit(
          state.copyWith(
            isLoadingDetail: false,
            detailError: FieldUpdate<String?>(failure.message),
          ),
        );
      },
      (detail) {
        emit(
          state.copyWith(
            isLoadingDetail: false,
            selectedDetail: FieldUpdate<QuizSubmissionDetail?>(detail),
          ),
        );
      },
    );
  }

  Future<void> _handleAnswerGradeSubmitted(
    QuizAnswerGradeSubmitted event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final nextSaving = Set<String>.of(state.savingAnswerIds)
      ..add(event.answerId);
    emit(state.clearedFeedback().copyWith(savingAnswerIds: nextSaving));

    final result = await gradeQuestionAnswerUseCase(
      GradeQuizQuestionAnswerInput(
        courseId: courseId,
        quizId: quizId,
        submissionId: event.submissionId,
        answerId: event.answerId,
        score: event.score,
      ),
    );
    final clearedSaving = Set<String>.of(state.savingAnswerIds)
      ..remove(event.answerId);

    result.fold(
      (failure) {
        emit(state.copyWith(savingAnswerIds: clearedSaving));
        _handleActionFailure(emit, failure);
      },
      (_) {
        final refreshedDetail = quizzesRepository
            .getCachedQuizSubmissionDetailSync(
              courseId,
              quizId,
              event.submissionId,
            );
        final nextDetail =
            refreshedDetail ??
            _patchDetailAnswerLocally(
              state.selectedDetail,
              event.answerId,
              event.score,
            );
        final promoted = nextDetail?.isGraded ?? false;
        final nextList = promoted
            ? state.submissions
                  .map(
                    (s) => s.submissionId == event.submissionId
                        ? s.copyWith(gradingStatus: GradingStatus.graded)
                        : s,
                  )
                  .toList(growable: false)
            : state.submissions;

        emit(
          state.copyWith(
            savingAnswerIds: clearedSaving,
            answerGradeSaveSuccess: true,
            selectedDetail: FieldUpdate<QuizSubmissionDetail?>(nextDetail),
            submissions: List<QuizSubmissionListItem>.unmodifiable(nextList),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  QuizSubmissionDetail? _patchDetailAnswerLocally(
    QuizSubmissionDetail? detail,
    String answerId,
    double score,
  ) {
    if (detail == null) return null;
    final nextQuestions = detail.questions
        .map((q) {
          final ans = q.studentAnswer;
          if (ans == null || ans.answerId != answerId) return q;
          return q.copyWith(
            studentAnswer: FieldUpdate<QuizSubmissionAnswer?>(
              ans.copyWith(
                score: FieldUpdate<double?>(score),
                isCorrect: FieldUpdate<bool?>(score >= q.points),
              ),
            ),
            score: FieldUpdate<double?>(score),
          );
        })
        .toList(growable: false);
    final nextTotal = nextQuestions.fold<double>(
      0.0,
      (sum, q) => sum + (q.score ?? q.studentAnswer?.score ?? 0.0),
    );
    final allAnsweredGraded = nextQuestions
        .where((q) => q.studentAnswer != null)
        .every((q) => (q.score ?? q.studentAnswer?.score) != null);
    return detail.copyWith(
      totalScore: FieldUpdate<double?>(nextTotal),
      gradingStatus: allAnsweredGraded
          ? GradingStatus.graded
          : detail.gradingStatus,
      questions: List<QuizSubmissionQuestion>.unmodifiable(nextQuestions),
    );
  }

  Future<void> _handleOverallGradeSubmitted(
    QuizOverallGradeSubmitted event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final busyNext = Set<String>.of(state.busySubmissionIds)
      ..add(event.submissionId);
    emit(
      state.clearedFeedback().copyWith(
        isSavingOverallGrade: true,
        busySubmissionIds: busyNext,
      ),
    );

    final result = await gradeQuizSubmissionUseCase(
      GradeQuizSubmissionInput(
        courseId: courseId,
        quizId: quizId,
        submissionId: event.submissionId,
        score: event.score,
      ),
    );
    final busyCleared = Set<String>.of(state.busySubmissionIds)
      ..remove(event.submissionId);

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            isSavingOverallGrade: false,
            busySubmissionIds: busyCleared,
          ),
        );
        _handleActionFailure(emit, failure);
      },
      (_) {
        final nextList = state.submissions
            .map(
              (item) => item.submissionId == event.submissionId
                  ? item.copyWith(gradingStatus: GradingStatus.graded)
                  : item,
            )
            .toList(growable: false);
        final nextDetail = state.selectedDetail?.copyWith(
          totalScore: FieldUpdate<double?>(event.score),
          gradingStatus: GradingStatus.graded,
        );
        emit(
          state.copyWith(
            isSavingOverallGrade: false,
            overallGradeSaveSuccess: true,
            busySubmissionIds: busyCleared,
            submissions: List<QuizSubmissionListItem>.unmodifiable(nextList),
            selectedDetail: FieldUpdate<QuizSubmissionDetail?>(nextDetail),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _handlePublishRequested(
    QuizGradesPublishRequested event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isPublishing: true));
    final result = await publishQuizGradesUseCase(courseId, quizId);
    result.fold(
      (failure) {
        emit(state.copyWith(isPublishing: false));
        _handleActionFailure(emit, failure);
      },
      (_) {
        emit(
          state.copyWith(
            isPublishing: false,
            publishSuccess: true,
            quiz: FieldUpdate<CourseQuiz?>(
              state.quiz?.copyWith(isPublished: true),
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _handleActionFailure(
    Emitter<QuizSubmissionsState> emit,
    Failure failure,
  ) {
    if (failure is CourseAccessRevokedFailure) {
      _emitRevoked(emit, failure.message);
      return;
    }
    final code = _extractErrorCode(failure);
    if (code == CourseQuizzesRemoteDataSourceImpl.instructorOnlyErrorCode) {
      emit(
        state.copyWith(
          nonInstructorForbidden: true,
          actionError: FieldUpdate<String?>(failure.message),
          actionErrorCode: FieldUpdate<String?>(code),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(code),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _emitRevoked(Emitter<QuizSubmissionsState> emit, String message) {
    emit(
      state.copyWith(
        isRefreshing: false,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  String? _extractErrorCode(Failure failure) =>
      failure is ServerFailure ? failure.errorCode : null;
}
