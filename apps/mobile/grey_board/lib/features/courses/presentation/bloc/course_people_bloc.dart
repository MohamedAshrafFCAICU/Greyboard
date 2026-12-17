import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_member.dart';
import '../../domain/entities/course_people_inputs.dart';
import '../../domain/repositories/i_course_people_repository.dart';
import '../../domain/usecases/get_course_people_usecase.dart';
import '../../domain/usecases/manage_enrollment_usecase.dart';
import '../../domain/usecases/reset_student_device_usecase.dart';
import '../../domain/usecases/respond_to_enrollment_usecase.dart';
import '../../domain/usecases/respond_to_enrollments_bulk_usecase.dart';
import 'course_people_event.dart';
import 'course_people_state.dart';

class CoursePeopleBlocParams {
  final String courseId;

  const CoursePeopleBlocParams({required this.courseId});
}

class CoursePeopleBloc extends Bloc<CoursePeopleEvent, CoursePeopleState> {
  final String courseId;
  final ICoursePeopleRepository repository;
  final GetCoursePeopleUseCase getCoursePeopleUseCase;
  final RespondToEnrollmentUseCase respondToEnrollmentUseCase;
  final RespondToEnrollmentsBulkUseCase respondToEnrollmentsBulkUseCase;
  final ManageEnrollmentUseCase manageEnrollmentUseCase;
  final ResetStudentDeviceUseCase resetStudentDeviceUseCase;

  int _loadSeq = 0;
  bool? _lastAllowWaitlist;
  StreamSubscription<CoursePeopleSnapshot>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  CoursePeopleBloc({
    required this.courseId,
    required this.repository,
    required this.getCoursePeopleUseCase,
    required this.respondToEnrollmentUseCase,
    required this.respondToEnrollmentsBulkUseCase,
    required this.manageEnrollmentUseCase,
    ResetStudentDeviceUseCase? resetStudentDeviceUseCase,
  }) : resetStudentDeviceUseCase =
           resetStudentDeviceUseCase ?? ResetStudentDeviceUseCase(repository),
       super(_seedInitialState(repository, courseId)) {
    on<CoursePeopleLoadRequested>(_onLoadRequested);
    on<CoursePeopleAllowWaitlistSynced>(_onAllowWaitlistSynced);
    on<CoursePeopleSearchChanged>(_onSearchChanged);
    on<CoursePeopleSegmentChanged>(_onSegmentChanged);
    on<CoursePeopleInstructorsSectionToggled>(_onInstructorsToggled);
    on<CoursePeopleStudentsSectionToggled>(_onStudentsToggled);
    on<CoursePeopleSelectionModeToggled>(_onSelectionModeToggled);
    on<CoursePeopleRequestSelectionToggled>(_onRequestSelectionToggled);
    on<CoursePeopleSelectAllRequestsToggled>(_onSelectAllRequestsToggled);
    on<CoursePeopleRespondRequested>(_onRespondRequested);
    on<CoursePeopleBulkRespondRequested>(_onBulkRespondRequested);
    on<CoursePeopleManageRequested>(_onManageRequested);
    on<CoursePeopleResetDeviceRequested>(_onResetDeviceRequested);
    on<CoursePeopleUpdatedFromStream>(_onUpdatedFromStream);
    on<CoursePeopleRemovedFromStream>(_onRemovedFromStream);
    on<CoursePeopleFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.peopleUpdates.listen((snapshot) {
      if (snapshot.courseId == courseId.trim()) {
        add(CoursePeopleUpdatedFromStream(snapshot));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CoursePeopleRemovedFromStream());
      }
    });
  }

  static CoursePeopleState _seedInitialState(
    ICoursePeopleRepository repository,
    String courseId,
  ) {
    final cached = repository.getCachedPeopleSync(courseId);
    if (cached != null) {
      return CoursePeopleState(
        status: CoursePeopleStatus.loaded,
        snapshot: cached.snapshot,
      );
    }
    return const CoursePeopleState();
  }

  Future<void> _onLoadRequested(
    CoursePeopleLoadRequested event,
    Emitter<CoursePeopleState> emit,
  ) async {
    _lastAllowWaitlist = event.allowWaitlist;
    final seq = ++_loadSeq;
    final hasVisible = state.hasVisibleContent;

    if (!event.allowWaitlist &&
        (state.activeSegment != CoursePeopleSegment.members ||
            state.isSelectionMode ||
            state.selectedUserIds.isNotEmpty)) {
      emit(
        state.copyWith(
          activeSegment: CoursePeopleSegment.members,
          isSelectionMode: false,
          selectedUserIds: const <String>{},
        ),
      );
    }

    emit(
      hasVisible
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(
              status: CoursePeopleStatus.loading,
            ),
    );

    final result = await getCoursePeopleUseCase(
      courseId,
      allowWaitlist: event.allowWaitlist,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) => emit(
        state.withLoadFailure(failure, isForceRefresh: event.forceRefresh),
      ),
      (snapshot) {
        final pruned = CoursePeopleState.pruneSelection(
          state.selectedUserIds,
          snapshot.pendingRequests,
        );
        emit(
          state.copyWith(
            status: CoursePeopleStatus.loaded,
            snapshot: FieldUpdate<CoursePeopleSnapshot?>(snapshot),
            isRefreshing: false,
            selectedUserIds: pruned,
            isSelectionMode: pruned.isNotEmpty && state.isSelectionMode,
          ),
        );
      },
    );
  }

  void _onAllowWaitlistSynced(
    CoursePeopleAllowWaitlistSynced event,
    Emitter<CoursePeopleState> emit,
  ) {
    final prev = _lastAllowWaitlist;
    _lastAllowWaitlist = event.allowWaitlist;
    if (prev == null || prev == event.allowWaitlist) return;

    emit(
      state.copyWith(
        activeSegment: CoursePeopleSegment.members,
        isSelectionMode: false,
        selectedUserIds: const <String>{},
      ),
    );
    add(
      CoursePeopleLoadRequested(
        allowWaitlist: event.allowWaitlist,
        forceRefresh: true,
      ),
    );
  }

  void _onSearchChanged(
    CoursePeopleSearchChanged event,
    Emitter<CoursePeopleState> emit,
  ) {
    if (event.query == state.searchQuery) return;
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onSegmentChanged(
    CoursePeopleSegmentChanged event,
    Emitter<CoursePeopleState> emit,
  ) {
    if (event.segment == state.activeSegment) return;
    final inRequests = event.segment == CoursePeopleSegment.requests;
    emit(
      state.copyWith(
        activeSegment: event.segment,
        isSelectionMode: inRequests ? state.isSelectionMode : false,
        selectedUserIds: inRequests ? state.selectedUserIds : const <String>{},
      ),
    );
  }

  void _onInstructorsToggled(
    CoursePeopleInstructorsSectionToggled event,
    Emitter<CoursePeopleState> emit,
  ) => emit(state.copyWith(instructorsExpanded: !state.instructorsExpanded));

  void _onStudentsToggled(
    CoursePeopleStudentsSectionToggled event,
    Emitter<CoursePeopleState> emit,
  ) => emit(state.copyWith(studentsExpanded: !state.studentsExpanded));

  void _onSelectionModeToggled(
    CoursePeopleSelectionModeToggled event,
    Emitter<CoursePeopleState> emit,
  ) {
    final next = event.enabled ?? !state.isSelectionMode;
    emit(
      state.copyWith(
        isSelectionMode: next,
        selectedUserIds: next ? state.selectedUserIds : const <String>{},
      ),
    );
  }

  void _onRequestSelectionToggled(
    CoursePeopleRequestSelectionToggled event,
    Emitter<CoursePeopleState> emit,
  ) {
    final next = Set<String>.of(state.selectedUserIds);
    if (!next.add(event.userId)) next.remove(event.userId);
    emit(state.copyWith(selectedUserIds: Set<String>.unmodifiable(next)));
  }

  void _onSelectAllRequestsToggled(
    CoursePeopleSelectAllRequestsToggled event,
    Emitter<CoursePeopleState> emit,
  ) {
    final allIds = state.pendingRequests.map((r) => r.userId).toSet();
    final allSelected =
        allIds.isNotEmpty && state.selectedUserIds.length == allIds.length;
    emit(
      state.copyWith(
        isSelectionMode: true,
        selectedUserIds: allSelected
            ? const <String>{}
            : Set<String>.unmodifiable(allIds),
      ),
    );
  }

  Future<void> _onRespondRequested(
    CoursePeopleRespondRequested event,
    Emitter<CoursePeopleState> emit,
  ) async {
    final userId = event.request.userId;
    if (state.busyUserIds.contains(userId) || state.isBulkSubmitting) return;

    emit(
      state.copyWith(
        busyUserIds: Set<String>.unmodifiable({...state.busyUserIds, userId}),
      ),
    );

    final result = await respondToEnrollmentUseCase(
      RespondToEnrollmentInput(
        courseId: courseId,
        userId: userId,
        response: event.response,
        idGenType: event.idGenType,
        pendingRequest: event.request,
      ),
    );

    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyUserIds)..remove(userId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyUserIds: nextBusy)),
      (snapshot) {
        final pruned = CoursePeopleState.pruneSelection(
          state.selectedUserIds,
          snapshot.pendingRequests,
        );
        emit(
          state.copyWith(
            status: CoursePeopleStatus.loaded,
            snapshot: FieldUpdate<CoursePeopleSnapshot?>(snapshot),
            busyUserIds: nextBusy,
            selectedUserIds: pruned,
            isSelectionMode: pruned.isNotEmpty && state.isSelectionMode,
            lastMutation: FieldUpdate<CoursePeopleMutationKind?>(
              event.response == EnrollmentResponseChoice.accept
                  ? CoursePeopleMutationKind.accepted
                  : CoursePeopleMutationKind.rejected,
            ),
            lastBulkResult: const FieldUpdate<BulkEnrollmentRespondResult?>(
              null,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onBulkRespondRequested(
    CoursePeopleBulkRespondRequested event,
    Emitter<CoursePeopleState> emit,
  ) async {
    final selected = state.selectedUserIds.toList(growable: false);
    if (selected.isEmpty || state.isBulkSubmitting) return;

    emit(state.copyWith(isBulkSubmitting: true));

    final res = await respondToEnrollmentsBulkUseCase(
      RespondToEnrollmentsBulkInput(
        courseId: courseId,
        userIds: selected,
        response: event.response,
      ),
    );

    res.fold(
      (f) => emit(state.withMutationFailure(f, isBulkSubmitting: false)),
      (payload) {
        final pruned = CoursePeopleState.pruneSelection(
          state.selectedUserIds,
          payload.snapshot.pendingRequests,
        );
        emit(
          state.copyWith(
            status: CoursePeopleStatus.loaded,
            snapshot: FieldUpdate<CoursePeopleSnapshot?>(payload.snapshot),
            isBulkSubmitting: false,
            isSelectionMode: false,
            selectedUserIds: pruned.isEmpty ? const <String>{} : pruned,
            lastMutation: const FieldUpdate<CoursePeopleMutationKind?>(
              CoursePeopleMutationKind.bulkResponded,
            ),
            lastBulkResult: FieldUpdate<BulkEnrollmentRespondResult?>(
              payload.result,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onManageRequested(
    CoursePeopleManageRequested event,
    Emitter<CoursePeopleState> emit,
  ) async {
    final userId = event.member.userId;
    if (state.busyUserIds.contains(userId) || state.isBulkSubmitting) return;

    emit(
      state.copyWith(
        busyUserIds: Set<String>.unmodifiable({...state.busyUserIds, userId}),
      ),
    );

    final result = await manageEnrollmentUseCase(
      ManageEnrollmentInput(
        courseId: courseId,
        userId: userId,
        action: event.action,
      ),
    );

    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyUserIds)..remove(userId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyUserIds: nextBusy)),
      (snapshot) {
        emit(
          state.copyWith(
            status: CoursePeopleStatus.loaded,
            snapshot: FieldUpdate<CoursePeopleSnapshot?>(snapshot),
            busyUserIds: nextBusy,
            lastMutation: FieldUpdate<CoursePeopleMutationKind?>(
              event.action == CoursePeopleAction.assignInstructor
                  ? CoursePeopleMutationKind.promoted
                  : CoursePeopleMutationKind.removed,
            ),
            lastBulkResult: const FieldUpdate<BulkEnrollmentRespondResult?>(
              null,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onResetDeviceRequested(
    CoursePeopleResetDeviceRequested event,
    Emitter<CoursePeopleState> emit,
  ) async {
    final userId = event.member.userId;
    if (state.busyUserIds.contains(userId) || state.isBulkSubmitting) return;

    emit(
      state.copyWith(
        busyUserIds: Set<String>.unmodifiable({...state.busyUserIds, userId}),
      ),
    );

    final result = await resetStudentDeviceUseCase(
      courseId: courseId,
      studentUserId: userId,
    );

    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyUserIds)..remove(userId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyUserIds: nextBusy)),
      (snapshot) {
        emit(
          state.copyWith(
            status: CoursePeopleStatus.loaded,
            snapshot: FieldUpdate<CoursePeopleSnapshot?>(snapshot),
            busyUserIds: nextBusy,
            lastMutation: const FieldUpdate<CoursePeopleMutationKind?>(
              CoursePeopleMutationKind.deviceReset,
            ),
            lastBulkResult: const FieldUpdate<BulkEnrollmentRespondResult?>(
              null,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onUpdatedFromStream(
    CoursePeopleUpdatedFromStream event,
    Emitter<CoursePeopleState> emit,
  ) {
    final pruned = CoursePeopleState.pruneSelection(
      state.selectedUserIds,
      event.snapshot.pendingRequests,
    );
    emit(
      state.copyWith(
        status: CoursePeopleStatus.loaded,
        snapshot: FieldUpdate<CoursePeopleSnapshot?>(event.snapshot),
        isRefreshing: false,
        selectedUserIds: pruned,
      ),
    );
  }

  void _onRemovedFromStream(
    CoursePeopleRemovedFromStream event,
    Emitter<CoursePeopleState> emit,
  ) {
    if (state.accessRevoked) return;
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    CoursePeopleFeedbackCleared event,
    Emitter<CoursePeopleState> emit,
  ) => emit(state.clearedFeedback());

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
