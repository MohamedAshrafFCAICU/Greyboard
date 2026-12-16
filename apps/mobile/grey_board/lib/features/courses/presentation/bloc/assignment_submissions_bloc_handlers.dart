part of 'assignment_submissions_bloc.dart';

extension _AssignmentSubmissionsHandlers on AssignmentSubmissionsBloc {
  Future<void> _handleDetailRequested(
    AssignmentSubmissionDetailRequested event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    final cached = assignmentsRepository.getCachedSubmissionDetailSync(
      courseId,
      assignmentId,
      event.submissionId,
    );
    if (cached != null) {
      emit(
        state.copyWith(
          isLoadingDetail: false,
          selectedDetail: FieldUpdate<InstructorSubmissionDetail?>(cached),
          detailError: const FieldUpdate<String?>(null),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isLoadingDetail: true,
        selectedDetail: const FieldUpdate<InstructorSubmissionDetail?>(null),
        detailError: const FieldUpdate<String?>(null),
      ),
    );
    final result = await getInstructorSubmissionDetailUseCase(
      courseId,
      assignmentId,
      event.submissionId,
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
            selectedDetail: FieldUpdate<InstructorSubmissionDetail?>(detail),
          ),
        );
      },
    );
  }

  Future<void> _handleGradeSubmitted(
    AssignmentSubmissionGradeSubmitted event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    final busyNext = Set<String>.of(state.busySubmissionIds)
      ..add(event.submissionId);
    emit(
      state.clearedFeedback().copyWith(
        isSavingGrade: true,
        busySubmissionIds: busyNext,
      ),
    );

    final result = await gradeSubmissionUseCase(
      GradeAssignmentSubmissionInput(
        courseId: courseId,
        assignmentId: assignmentId,
        submissionId: event.submissionId,
        score: event.score,
      ),
    );
    final busyCleared = Set<String>.of(state.busySubmissionIds)
      ..remove(event.submissionId);

    result.fold(
      (failure) {
        emit(
          state.copyWith(isSavingGrade: false, busySubmissionIds: busyCleared),
        );
        _handleActionFailure(emit, failure);
      },
      (_) {
        final nowUtc = DateTime.now().toUtc();
        final nextList = state.submissions
            .map(
              (item) => item.submissionId == event.submissionId
                  ? item.copyWith(
                      grade: event.score,
                      gradingStatus: GradingStatus.graded,
                    )
                  : item,
            )
            .toList(growable: false);
        final currentDetail = state.selectedDetail;
        final nextDetail =
            currentDetail != null &&
                currentDetail.submissionId == event.submissionId
            ? currentDetail.copyWith(
                grade: event.score,
                gradingStatus: GradingStatus.graded,
                gradedAt: nowUtc,
              )
            : currentDetail;
        emit(
          state.copyWith(
            isSavingGrade: false,
            gradeSaveSuccess: true,
            busySubmissionIds: busyCleared,
            submissions: List<AssignmentSubmissionListItem>.unmodifiable(
              nextList,
            ),
            selectedDetail: FieldUpdate<InstructorSubmissionDetail?>(
              nextDetail,
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _handlePublishRequested(
    AssignmentGradesPublishRequested event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isPublishing: true));

    final result = await publishGradesUseCase(courseId, assignmentId);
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
            assignment: FieldUpdate<CourseAssignment?>(
              state.assignment?.copyWith(isPublishedLocally: true),
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _handlePlagiarismReportRequested(
    AssignmentPlagiarismReportRequested event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    final cached = !event.forceRefresh
        ? assignmentsRepository.getCachedPlagiarismReportSync(
            courseId,
            assignmentId,
            event.submissionId,
          )
        : null;
    if (cached != null) {
      emit(
        state.clearedFeedback().copyWith(
          isLoadingReport: false,
          reportNotReady: false,
          plagiarismReport: FieldUpdate<PlagiarismReport?>(cached),
          reportError: const FieldUpdate<String?>(null),
        ),
      );
      return;
    }

    final keepExisting = event.forceRefresh && state.plagiarismReport != null;
    emit(
      state.clearedFeedback().copyWith(
        isLoadingReport: true,
        reportNotReady: false,
        plagiarismReport: keepExisting
            ? null
            : const FieldUpdate<PlagiarismReport?>(null),
        reportError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await getPlagiarismReportUseCase(
      courseId,
      assignmentId,
      event.submissionId,
      forceRefresh: event.forceRefresh,
    );
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(state.copyWith(isLoadingReport: false));
          _emitRevoked(emit, failure.message);
          return;
        }
        final code = _extractErrorCode(failure);
        final notReady =
            code ==
            CourseAssignmentsRemoteDataSourceImpl
                .plagiarismReportNotReadyErrorCode;
        if (keepExisting && !notReady) {
          emit(state.copyWith(isLoadingReport: false));
          _handleActionFailure(emit, failure);
          return;
        }
        emit(
          state.copyWith(
            isLoadingReport: false,
            reportNotReady: notReady,
            plagiarismReport: notReady
                ? const FieldUpdate<PlagiarismReport?>(null)
                : null,
            reportError: FieldUpdate<String?>(
              notReady ? null : failure.message,
            ),
          ),
        );
      },
      (report) {
        emit(
          state.copyWith(
            isLoadingReport: false,
            reportNotReady: false,
            plagiarismReport: FieldUpdate<PlagiarismReport?>(report),
          ),
        );
      },
    );
  }

  Future<void> _handlePlagiarismStatusToggled(
    AssignmentPlagiarismStatusToggled event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isUpdatingPlagiarism: true));

    final result = await updatePlagiarismStatusUseCase(
      UpdatePlagiarismStatusInput(
        courseId: courseId,
        assignmentId: assignmentId,
        submissionId: event.submissionId,
        isCheated: event.isCheated,
      ),
    );
    result.fold(
      (failure) {
        emit(state.copyWith(isUpdatingPlagiarism: false));
        _handleActionFailure(emit, failure);
      },
      (_) {
        final nextList = state.submissions
            .map(
              (item) => item.submissionId == event.submissionId
                  ? item.copyWith(isCheated: event.isCheated)
                  : item,
            )
            .toList(growable: false);
        final currentDetail = state.selectedDetail;
        final nextDetail =
            currentDetail != null &&
                currentDetail.submissionId == event.submissionId
            ? currentDetail.copyWith(isCheated: event.isCheated)
            : currentDetail;
        final nextReport = state.plagiarismReport?.copyWith(
          isCheated: event.isCheated,
        );
        emit(
          state.copyWith(
            isUpdatingPlagiarism: false,
            plagiarismStatusUpdated: true,
            submissions: List<AssignmentSubmissionListItem>.unmodifiable(
              nextList,
            ),
            selectedDetail: FieldUpdate<InstructorSubmissionDetail?>(
              nextDetail,
            ),
            plagiarismReport: FieldUpdate<PlagiarismReport?>(nextReport),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _handleActionFailure(
    Emitter<AssignmentSubmissionsState> emit,
    Failure failure,
  ) {
    if (failure is CourseAccessRevokedFailure) {
      _emitRevoked(emit, failure.message);
      return;
    }
    final code = _extractErrorCode(failure);
    if (code == CourseAssignmentsRemoteDataSourceImpl.instructorOnlyErrorCode) {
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

  void _emitRevoked(Emitter<AssignmentSubmissionsState> emit, String message) {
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
