part of 'course_live_sessions_bloc.dart';

extension _CourseLiveSessionsViolationsPart on CourseLiveSessionsBloc {
  Future<void> handleViolationsRequested(
    CourseLiveSessionViolationsRequested event,
    Emitter<CourseLiveSessionsState> emit,
  ) async {
    final sessionId = event.sessionId;
    final cached = !event.forceRefresh
        ? repository.getCachedViolationsSync(courseId, sessionId)
        : null;
    if (cached != null) {
      final nextMap = Map<String, List<LiveSessionViolation>>.of(
        state.violationsBySession,
      )..[sessionId] = cached;
      emit(
        state.copyWith(
          violationsBySession:
              Map<String, List<LiveSessionViolation>>.unmodifiable(nextMap),
          loadingViolationsSessionId: const FieldUpdate<String?>(null),
          violationsError: const FieldUpdate<String?>(null),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        loadingViolationsSessionId: FieldUpdate<String?>(sessionId),
        violationsError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await getViolationsUseCase(
      courseId,
      sessionId,
      forceRefresh: event.forceRefresh,
    );
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              loadingViolationsSessionId: const FieldUpdate<String?>(null),
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: DateTime.now().microsecondsSinceEpoch,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            loadingViolationsSessionId: const FieldUpdate<String?>(null),
            violationsError: FieldUpdate<String?>(failure.message),
          ),
        );
      },
      (items) {
        final nextMap = Map<String, List<LiveSessionViolation>>.of(
          state.violationsBySession,
        )..[sessionId] = items;
        emit(
          state.copyWith(
            loadingViolationsSessionId: const FieldUpdate<String?>(null),
            violationsError: const FieldUpdate<String?>(null),
            violationsBySession:
                Map<String, List<LiveSessionViolation>>.unmodifiable(nextMap),
          ),
        );
      },
    );
  }
}
