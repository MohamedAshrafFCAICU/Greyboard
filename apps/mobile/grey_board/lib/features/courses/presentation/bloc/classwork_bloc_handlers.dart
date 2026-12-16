part of 'classwork_bloc.dart';

extension _ClassworkBlocMutationHandlers on ClassworkBloc {
  Future<void> _handleMySubmissionRequested(
    ClassworkMySubmissionRequested event,
    Emitter<ClassworkState> emit,
  ) => _fetchMySubmissionFor(event.assignmentId, emit);

  Future<void> _fetchMySubmissionFor(
    String assignmentId,
    Emitter<ClassworkState> emit,
  ) async {
    if (state.loadingSubmissionIds.contains(assignmentId)) return;
    final nextLoading = Set<String>.of(state.loadingSubmissionIds)
      ..add(assignmentId);
    emit(state.copyWith(loadingSubmissionIds: nextLoading));

    final result = await getMySubmissionUseCase(courseId, assignmentId);
    final clearedLoading = Set<String>.of(state.loadingSubmissionIds)
      ..remove(assignmentId);

    result.fold(
      (failure) {
        emit(state.copyWith(loadingSubmissionIds: clearedLoading));
        if (failure is CourseAccessRevokedFailure) {
          _emitRevoked(emit, failure.message);
        } else if (!failure.isPassiveConnectivityFailure) {
          _emitErrorToast(emit, failure);
        }
      },
      (submission) {
        final nextMap = Map<String, StudentAssignmentSubmission?>.of(
          state.mySubmissionsByAssignmentId,
        )..[assignmentId] = submission;
        final nextHydratedSubs = Set<String>.of(state.hydratedMySubmissionIds)
          ..add(assignmentId);
        emit(
          state.copyWith(
            loadingSubmissionIds: clearedLoading,
            hydratedMySubmissionIds: Set<String>.unmodifiable(nextHydratedSubs),
            mySubmissionsByAssignmentId:
                Map<String, StudentAssignmentSubmission?>.unmodifiable(nextMap),
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteRequested(
    ClassworkDeleteAssignmentRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    final id = event.assignmentId;
    final nextBusy = Set<String>.of(state.busyAssignmentIds)..add(id);
    emit(state.copyWith(busyAssignmentIds: nextBusy));

    final result = await deleteAssignmentUseCase(courseId, id);
    final clearedBusy = Set<String>.of(state.busyAssignmentIds)..remove(id);

    result.fold(
      (failure) {
        emit(state.copyWith(busyAssignmentIds: clearedBusy));
        if (failure is CourseAccessRevokedFailure) {
          _emitRevoked(emit, failure.message);
        } else {
          _emitErrorToast(emit, failure);
        }
      },
      (_) {
        final nextHydratedDetails = Set<String>.of(state.hydratedDetailIds)
          ..remove(id);
        final nextHydratedSubs = Set<String>.of(state.hydratedMySubmissionIds)
          ..remove(id);
        emit(
          state.copyWith(
            busyAssignmentIds: clearedBusy,
            expandedIds: Set<String>.of(state.expandedIds)..remove(id),
            hydratedDetailIds: Set<String>.unmodifiable(nextHydratedDetails),
            hydratedMySubmissionIds: Set<String>.unmodifiable(nextHydratedSubs),
            lastMutation: const FieldUpdate<ClassworkMutationKind?>(
              ClassworkMutationKind.deleted,
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _handleSubmitRequested(
    ClassworkSubmitAssignmentRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));

    final result = await submitAssignmentUseCase(event.input);
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (
      submission,
    ) {
      final nextSubs = Map<String, StudentAssignmentSubmission?>.of(
        state.mySubmissionsByAssignmentId,
      )..[event.input.assignmentId] = submission;
      final nextHydratedSubs = Set<String>.of(state.hydratedMySubmissionIds)
        ..add(event.input.assignmentId);
      emit(
        state.copyWith(
          isSubmitting: false,
          submissionSuccess: true,
          hydratedMySubmissionIds: Set<String>.unmodifiable(nextHydratedSubs),
          mySubmissionsByAssignmentId:
              Map<String, StudentAssignmentSubmission?>.unmodifiable(nextSubs),
          lastMutation: const FieldUpdate<ClassworkMutationKind?>(
            ClassworkMutationKind.submitted,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _handleDeleteMySubmissionRequested(
    ClassworkDeleteMySubmissionRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));

    final result = await deleteMySubmissionUseCase(
      courseId,
      event.assignmentId,
    );
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (_) {
      final nextSubs = Map<String, StudentAssignmentSubmission?>.of(
        state.mySubmissionsByAssignmentId,
      )..[event.assignmentId] = null;
      final nextHydratedSubs = Set<String>.of(state.hydratedMySubmissionIds)
        ..add(event.assignmentId);
      emit(
        state.copyWith(
          isSubmitting: false,
          submissionDeleteSuccess: true,
          hydratedMySubmissionIds: Set<String>.unmodifiable(nextHydratedSubs),
          mySubmissionsByAssignmentId:
              Map<String, StudentAssignmentSubmission?>.unmodifiable(nextSubs),
          lastMutation: const FieldUpdate<ClassworkMutationKind?>(
            ClassworkMutationKind.submissionDeleted,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  void _emitSubmissionFailure(Emitter<ClassworkState> emit, Failure failure) {
    if (failure is CourseAccessRevokedFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          accessRevoked: true,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is MediaInputFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorMediaErrorCode: FieldUpdate<MediaInputErrorCode?>(failure.code),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is ValidationFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorFieldErrors: failure.fieldErrors ?? const {},
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        isSubmitting: false,
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(_extractErrorCode(failure)),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _emitRevoked(Emitter<ClassworkState> emit, String message) {
    emit(
      state.copyWith(
        isRefreshing: false,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _emitErrorToast(
    Emitter<ClassworkState> emit,
    Failure failure, {
    bool? isRefreshing,
  }) {
    emit(
      state.copyWith(
        isRefreshing: isRefreshing ?? state.isRefreshing,
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(_extractErrorCode(failure)),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  String? _extractErrorCode(Failure failure) =>
      failure is ServerFailure ? failure.errorCode : null;
}
