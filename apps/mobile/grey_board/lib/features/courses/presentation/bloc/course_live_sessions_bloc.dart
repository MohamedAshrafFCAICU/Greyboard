import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/repositories/i_course_live_sessions_repository.dart';
import '../../domain/usecases/course_live_sessions_usecases.dart';
import 'course_live_sessions_event.dart';
import 'course_live_sessions_state.dart';

part 'course_live_sessions_bloc_violations_part.dart';

class CourseLiveSessionsBlocParams {
  final String courseId;

  const CourseLiveSessionsBlocParams({required this.courseId});
}

class CourseLiveSessionsBloc
    extends Bloc<CourseLiveSessionsEvent, CourseLiveSessionsState> {
  static const String createdMessageKey = 'live_session_created';
  static const String startedMessageKey = 'live_session_started';
  static const String endedMessageKey = 'live_session_ended';
  static const String deletedMessageKey = 'live_session_deleted';

  final String courseId;
  final ICourseLiveSessionsRepository repository;
  final GetCourseLiveSessionsUseCase getLiveSessionsUseCase;
  final CreateLiveSessionUseCase createLiveSessionUseCase;
  final StartLiveSessionUseCase startLiveSessionUseCase;
  final EndLiveSessionUseCase endLiveSessionUseCase;
  final DeleteLiveSessionUseCase deleteLiveSessionUseCase;
  final GetLiveSessionViolationsUseCase getViolationsUseCase;

  StreamSubscription<CourseLiveSessionsCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;
  int _loadSeq = 0;

  CourseLiveSessionsBloc({
    required this.courseId,
    required this.repository,
    required this.getLiveSessionsUseCase,
    required this.createLiveSessionUseCase,
    required this.startLiveSessionUseCase,
    required this.endLiveSessionUseCase,
    required this.deleteLiveSessionUseCase,
    required this.getViolationsUseCase,
  }) : super(_initialState(courseId, repository)) {
    on<CourseLiveSessionsLoadRequested>(_onLoadRequested);
    on<CourseLiveSessionCreateSubmitted>(_onCreateSubmitted);
    on<CourseLiveSessionStartRequested>(_onStartRequested);
    on<CourseLiveSessionEndRequested>(_onEndRequested);
    on<CourseLiveSessionDeleteRequested>(_onDeleteRequested);
    on<CourseLiveSessionViolationsRequested>(handleViolationsRequested);
    on<CourseLiveSessionsCacheUpdated>(_onCacheUpdated);
    on<CourseLiveSessionsAccessRevokedDetected>(_onAccessRevoked);
    on<CourseLiveSessionsFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.liveSessionsUpdates.listen((update) {
      if (update.courseId == courseId && !isClosed) {
        add(CourseLiveSessionsCacheUpdated(update.sessions));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedCourseId) {
      if (removedCourseId == courseId && !isClosed) {
        add(const CourseLiveSessionsAccessRevokedDetected());
      }
    });
  }

  static CourseLiveSessionsState _initialState(
    String courseId,
    ICourseLiveSessionsRepository repository,
  ) {
    final cached = repository.getCachedLiveSessionsSync(courseId);
    if (cached != null) {
      return CourseLiveSessionsState(
        courseId: courseId,
        status: CourseLiveSessionsStatus.loaded,
        sessions: cached.sessions,
      );
    }
    return CourseLiveSessionsState(courseId: courseId);
  }

  Future<void> _onLoadRequested(
    CourseLiveSessionsLoadRequested event,
    Emitter<CourseLiveSessionsState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasCached = state.hasVisibleContent;
    if (hasCached) {
      emit(
        state.copyWith(
          isRefreshing: true,
          errorMessage: const FieldUpdate<String?>(null),
        ),
      );
    } else {
      emit(
        state.copyWith(
          status: CourseLiveSessionsStatus.loading,
          errorMessage: const FieldUpdate<String?>(null),
        ),
      );
    }

    final result = await getLiveSessionsUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (isClosed || seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isRefreshing: false,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: DateTime.now().microsecondsSinceEpoch,
            ),
          );
          return;
        }
        if (hasCached) {
          final errorCode = failure is ServerFailure ? failure.errorCode : null;
          emit(
            state.copyWith(
              status: CourseLiveSessionsStatus.loaded,
              isRefreshing: false,
              actionErrorCode: FieldUpdate<String?>(errorCode),
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: DateTime.now().microsecondsSinceEpoch,
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: CourseLiveSessionsStatus.error,
              isRefreshing: false,
              errorMessage: FieldUpdate<String?>(failure.message),
            ),
          );
        }
      },
      (sessions) => emit(
        state.copyWith(
          status: CourseLiveSessionsStatus.loaded,
          sessions: sessions,
          isRefreshing: false,
          errorMessage: const FieldUpdate<String?>(null),
        ),
      ),
    );
  }

  Future<void> _onCreateSubmitted(
    CourseLiveSessionCreateSubmitted event,
    Emitter<CourseLiveSessionsState> emit,
  ) async {
    if (state.isCreating) return;
    emit(
      state.copyWith(
        isCreating: true,
        actionMessage: const FieldUpdate<String?>(null),
        actionErrorCode: const FieldUpdate<String?>(null),
        actionError: const FieldUpdate<String?>(null),
        fieldErrors: const <String, List<String>>{},
      ),
    );

    final result = await createLiveSessionUseCase(event.input);
    if (isClosed) return;

    result.fold(
      (failure) => _emitMutationFailure(
        emit,
        failure,
        clearCreating: true,
        fieldErrors: failure is ValidationFailure
            ? (failure.fieldErrors ?? const {})
            : const {},
      ),
      (created) => emit(
        state.copyWith(
          status: CourseLiveSessionsStatus.loaded,
          sessions: _upsertInList(state.sessions, created),
          isCreating: false,
          actionMessage: const FieldUpdate<String?>(createdMessageKey),
          actionErrorCode: const FieldUpdate<String?>(null),
          actionError: const FieldUpdate<String?>(null),
          fieldErrors: const <String, List<String>>{},
          actionTimestamp: DateTime.now().microsecondsSinceEpoch,
        ),
      ),
    );
  }

  Future<void> _onStartRequested(
    CourseLiveSessionStartRequested event,
    Emitter<CourseLiveSessionsState> emit,
  ) => _runSessionMutation(
    sessionId: event.sessionId,
    emit: emit,
    action: () => startLiveSessionUseCase(courseId, event.sessionId),
    successKey: startedMessageKey,
  );

  Future<void> _onEndRequested(
    CourseLiveSessionEndRequested event,
    Emitter<CourseLiveSessionsState> emit,
  ) => _runSessionMutation(
    sessionId: event.sessionId,
    emit: emit,
    action: () => endLiveSessionUseCase(courseId, event.sessionId),
    successKey: endedMessageKey,
  );

  Future<void> _runSessionMutation({
    required String sessionId,
    required Emitter<CourseLiveSessionsState> emit,
    required Future<dynamic> Function() action,
    required String successKey,
  }) async {
    if (state.busySessionIds.contains(sessionId)) return;
    emit(
      state.copyWith(
        busySessionIds: Set<String>.unmodifiable({
          ...state.busySessionIds,
          sessionId,
        }),
      ),
    );

    final result = await action();
    if (isClosed) return;

    final nextBusy = Set<String>.of(state.busySessionIds)..remove(sessionId);
    result.fold(
      (Failure failure) => _emitMutationFailure(
        emit,
        failure,
        nextBusy: Set<String>.unmodifiable(nextBusy),
      ),
      (CourseLiveSession updated) => emit(
        state.copyWith(
          status: CourseLiveSessionsStatus.loaded,
          sessions: _upsertInList(state.sessions, updated),
          busySessionIds: Set<String>.unmodifiable(nextBusy),
          actionMessage: FieldUpdate<String?>(successKey),
          actionErrorCode: const FieldUpdate<String?>(null),
          actionError: const FieldUpdate<String?>(null),
          actionTimestamp: DateTime.now().microsecondsSinceEpoch,
        ),
      ),
    );
  }

  Future<void> _onDeleteRequested(
    CourseLiveSessionDeleteRequested event,
    Emitter<CourseLiveSessionsState> emit,
  ) async {
    final sessionId = event.sessionId;
    if (state.busySessionIds.contains(sessionId)) return;
    emit(
      state.copyWith(
        busySessionIds: Set<String>.unmodifiable({
          ...state.busySessionIds,
          sessionId,
        }),
      ),
    );

    final result = await deleteLiveSessionUseCase(courseId, sessionId);
    if (isClosed) return;

    final nextBusy = Set<String>.of(state.busySessionIds)..remove(sessionId);
    result.fold(
      (failure) => _emitMutationFailure(
        emit,
        failure,
        nextBusy: Set<String>.unmodifiable(nextBusy),
      ),
      (_) {
        final remaining = List<CourseLiveSession>.unmodifiable(
          state.sessions.where((s) => s.id != sessionId),
        );
        final nextViolations = Map<String, List<LiveSessionViolation>>.of(
          state.violationsBySession,
        )..remove(sessionId);
        emit(
          state.copyWith(
            status: CourseLiveSessionsStatus.loaded,
            sessions: remaining,
            busySessionIds: Set<String>.unmodifiable(nextBusy),
            violationsBySession:
                Map<String, List<LiveSessionViolation>>.unmodifiable(
                  nextViolations,
                ),
            actionMessage: const FieldUpdate<String?>(deletedMessageKey),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionError: const FieldUpdate<String?>(null),
            actionTimestamp: DateTime.now().microsecondsSinceEpoch,
          ),
        );
      },
    );
  }

  void _emitMutationFailure(
    Emitter<CourseLiveSessionsState> emit,
    Failure failure, {
    bool clearCreating = false,
    Set<String>? nextBusy,
    Map<String, List<String>> fieldErrors = const {},
  }) {
    if (failure is CourseAccessRevokedFailure) {
      emit(
        state.copyWith(
          isCreating: clearCreating ? false : state.isCreating,
          busySessionIds: nextBusy ?? state.busySessionIds,
          accessRevoked: true,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: DateTime.now().microsecondsSinceEpoch,
        ),
      );
      return;
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    emit(
      state.copyWith(
        isCreating: clearCreating ? false : state.isCreating,
        busySessionIds: nextBusy ?? state.busySessionIds,
        actionMessage: const FieldUpdate<String?>(null),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionError: FieldUpdate<String?>(failure.message),
        fieldErrors: fieldErrors,
        actionTimestamp: DateTime.now().microsecondsSinceEpoch,
      ),
    );
  }

  void _onCacheUpdated(
    CourseLiveSessionsCacheUpdated event,
    Emitter<CourseLiveSessionsState> emit,
  ) => emit(
    state.copyWith(
      status: CourseLiveSessionsStatus.loaded,
      sessions: event.sessions,
    ),
  );

  void _onAccessRevoked(
    CourseLiveSessionsAccessRevokedDetected event,
    Emitter<CourseLiveSessionsState> emit,
  ) => emit(state.copyWith(accessRevoked: true));

  void _onFeedbackCleared(
    CourseLiveSessionsFeedbackCleared event,
    Emitter<CourseLiveSessionsState> emit,
  ) => emit(
    state.copyWith(
      actionMessage: const FieldUpdate<String?>(null),
      actionErrorCode: const FieldUpdate<String?>(null),
      actionError: const FieldUpdate<String?>(null),
      fieldErrors: const <String, List<String>>{},
    ),
  );

  static List<CourseLiveSession> _upsertInList(
    List<CourseLiveSession> current,
    CourseLiveSession target,
  ) {
    final mutable = List<CourseLiveSession>.of(current);
    final idx = mutable.indexWhere((s) => s.id == target.id);
    if (idx >= 0) {
      mutable[idx] = target;
    } else {
      mutable.add(target);
    }
    mutable.sort((a, b) {
      final aLive = a.isLive ? 1 : 0;
      final bLive = b.isLive ? 1 : 0;
      if (aLive != bLive) return bLive.compareTo(aLive);
      return b.createdOnUtc.compareTo(a.createdOnUtc);
    });
    return List<CourseLiveSession>.unmodifiable(mutable);
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
