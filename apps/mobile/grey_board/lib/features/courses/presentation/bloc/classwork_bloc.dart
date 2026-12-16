import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../../domain/usecases/create_assignment_usecase.dart';
import '../../domain/usecases/delete_assignment_usecase.dart';
import '../../domain/usecases/delete_my_submission_usecase.dart';
import '../../domain/usecases/get_assignment_detail_usecase.dart';
import '../../domain/usecases/get_course_assignments_usecase.dart';
import '../../domain/usecases/get_my_assignment_submission_usecase.dart';
import '../../domain/usecases/submit_assignment_usecase.dart';
import '../../domain/usecases/update_assignment_usecase.dart';
import 'classwork_event.dart';
import 'classwork_state.dart';

part 'classwork_bloc_handlers.dart';

class ClassworkBlocParams {
  final String courseId;

  const ClassworkBlocParams({required this.courseId});
}

class ClassworkBloc extends Bloc<ClassworkEvent, ClassworkState> {
  final String courseId;
  final ICourseAssignmentsRepository repository;
  final GetCourseAssignmentsUseCase getAssignmentsUseCase;
  final GetAssignmentDetailUseCase getAssignmentDetailUseCase;
  final CreateAssignmentUseCase createAssignmentUseCase;
  final UpdateAssignmentUseCase updateAssignmentUseCase;
  final DeleteAssignmentUseCase deleteAssignmentUseCase;
  final GetMyAssignmentSubmissionUseCase getMySubmissionUseCase;
  final SubmitAssignmentUseCase submitAssignmentUseCase;
  final DeleteMySubmissionUseCase deleteMySubmissionUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseAssignmentsCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  ClassworkBloc({
    required this.courseId,
    required this.repository,
    required this.getAssignmentsUseCase,
    required this.getAssignmentDetailUseCase,
    required this.createAssignmentUseCase,
    required this.updateAssignmentUseCase,
    required this.deleteAssignmentUseCase,
    required this.getMySubmissionUseCase,
    required this.submitAssignmentUseCase,
    required this.deleteMySubmissionUseCase,
  }) : super(_seedInitialState(repository: repository, courseId: courseId)) {
    on<ClassworkLoadRequested>(_onLoadRequested);
    on<ClassworkSegmentChanged>(_onSegmentChanged);
    on<ClassworkAssignmentExpansionToggled>(_onExpansionToggled);
    on<ClassworkPrepareEditRequested>(_onPrepareEditRequested);
    on<ClassworkEditPromptConsumed>(_onEditPromptConsumed);
    on<ClassworkCreateAssignmentRequested>(_onCreateRequested);
    on<ClassworkUpdateAssignmentRequested>(_onUpdateRequested);
    on<ClassworkDeleteAssignmentRequested>(_handleDeleteRequested);
    on<ClassworkMySubmissionRequested>(_handleMySubmissionRequested);
    on<ClassworkSubmitAssignmentRequested>(_handleSubmitRequested);
    on<ClassworkDeleteMySubmissionRequested>(
      _handleDeleteMySubmissionRequested,
    );
    on<ClassworkAssignmentsUpdatedFromStream>(_onUpdatedFromStream);
    on<ClassworkCourseRemovedFromStream>(_onCourseRemovedFromStream);
    on<ClassworkFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.assignmentsUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        add(ClassworkAssignmentsUpdatedFromStream(update));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const ClassworkCourseRemovedFromStream());
      }
    });
  }

  static ClassworkState _seedInitialState({
    required ICourseAssignmentsRepository repository,
    required String courseId,
  }) {
    final snapshot = repository.getCachedAssignmentsSync(courseId);
    if (snapshot != null) {
      return ClassworkState(
        status: ClassworkStatus.loaded,
        assignments: snapshot.assignments,
        mySubmissionsByAssignmentId: snapshot.mySubmissionsByAssignmentId,
      );
    }
    return const ClassworkState();
  }

  Future<void> _onLoadRequested(
    ClassworkLoadRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasVisible = state.hasVisibleContent;

    if (hasVisible) {
      emit(
        state.copyWith(
          isRefreshing: true,
          hydratedDetailIds: event.forceRefresh
              ? const <String>{}
              : state.hydratedDetailIds,
          hydratedMySubmissionIds: event.forceRefresh
              ? const <String>{}
              : state.hydratedMySubmissionIds,
        ),
      );
    } else {
      emit(state.clearedFeedback().copyWith(status: ClassworkStatus.loading));
    }

    final result = await getAssignmentsUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          _emitRevoked(emit, failure.message);
          return;
        }
        if (hasVisible) {
          if (!event.forceRefresh && failure.isPassiveConnectivityFailure) {
            emit(state.copyWith(isRefreshing: false));
            return;
          }
          _emitErrorToast(emit, failure, isRefreshing: false);
        } else {
          emit(
            state.copyWith(
              status: ClassworkStatus.error,
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(_extractErrorCode(failure)),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (items) {
        emit(
          state.copyWith(
            status: ClassworkStatus.loaded,
            assignments: items,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onSegmentChanged(
    ClassworkSegmentChanged event,
    Emitter<ClassworkState> emit,
  ) {
    if (state.activeSegment == event.segment) return;
    emit(state.copyWith(activeSegment: event.segment));
  }

  Future<void> _onExpansionToggled(
    ClassworkAssignmentExpansionToggled event,
    Emitter<ClassworkState> emit,
  ) async {
    final id = event.assignmentId;
    final nextExpanded = Set<String>.of(state.expandedIds);
    final isExpanding = !nextExpanded.contains(id);
    if (isExpanding) {
      nextExpanded.add(id);
    } else {
      nextExpanded.remove(id);
    }
    emit(state.copyWith(expandedIds: nextExpanded));

    if (!isExpanding) return;

    final target = state.assignments.firstWhereOrNull((a) => a.id == id);
    if (target == null) return;

    final futures = <Future<void>>[];
    if (!target.hasHydratedDetail &&
        !state.hydratedDetailIds.contains(id) &&
        !state.loadingDetailIds.contains(id)) {
      futures.add(_fetchDetailFor(id, emit));
    }
    if (event.isStudentView &&
        !state.hydratedMySubmissionIds.contains(id) &&
        !state.loadingSubmissionIds.contains(id)) {
      futures.add(_fetchMySubmissionFor(id, emit));
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> _fetchDetailFor(
    String assignmentId,
    Emitter<ClassworkState> emit,
  ) async {
    final nextLoading = Set<String>.of(state.loadingDetailIds)
      ..add(assignmentId);
    emit(state.copyWith(loadingDetailIds: nextLoading));

    final result = await getAssignmentDetailUseCase(courseId, assignmentId);
    final clearedLoading = Set<String>.of(state.loadingDetailIds)
      ..remove(assignmentId);

    result.fold(
      (failure) {
        emit(state.copyWith(loadingDetailIds: clearedLoading));
        if (failure is CourseAccessRevokedFailure) {
          _emitRevoked(emit, failure.message);
        } else if (!failure.isPassiveConnectivityFailure) {
          _emitErrorToast(emit, failure);
        }
      },
      (detail) {
        final nextList = state.assignments
            .map((a) => a.id == detail.id ? detail : a)
            .toList(growable: false);
        final nextHydratedDetails = Set<String>.of(state.hydratedDetailIds)
          ..add(assignmentId);
        emit(
          state.copyWith(
            loadingDetailIds: clearedLoading,
            hydratedDetailIds: Set<String>.unmodifiable(nextHydratedDetails),
            assignments: List<CourseAssignment>.unmodifiable(nextList),
          ),
        );
      },
    );
  }

  Future<void> _onPrepareEditRequested(
    ClassworkPrepareEditRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    final id = event.assignmentId;
    final existing = state.assignments.firstWhereOrNull((a) => a.id == id);
    if (existing == null) return;

    if (existing.hasHydratedDetail) {
      emit(
        state.copyWith(
          readyToEditAssignment: FieldUpdate<CourseAssignment?>(existing),
          editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    final nextBusy = Set<String>.of(state.busyAssignmentIds)..add(id);
    emit(state.copyWith(busyAssignmentIds: nextBusy));

    final result = await getAssignmentDetailUseCase(courseId, id);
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
      (detail) {
        final nextList = state.assignments
            .map((a) => a.id == detail.id ? detail : a)
            .toList(growable: false);
        final nextHydratedDetails = Set<String>.of(state.hydratedDetailIds)
          ..add(id);
        emit(
          state.copyWith(
            busyAssignmentIds: clearedBusy,
            hydratedDetailIds: Set<String>.unmodifiable(nextHydratedDetails),
            assignments: List<CourseAssignment>.unmodifiable(nextList),
            readyToEditAssignment: FieldUpdate<CourseAssignment?>(detail),
            editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onEditPromptConsumed(
    ClassworkEditPromptConsumed event,
    Emitter<ClassworkState> emit,
  ) {
    emit(
      state.copyWith(
        readyToEditAssignment: const FieldUpdate<CourseAssignment?>(null),
        editTriggerTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  Future<void> _onCreateRequested(
    ClassworkCreateAssignmentRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));

    final result = await createAssignmentUseCase(event.input);
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (created) {
      final nextHydratedDetails = Set<String>.of(state.hydratedDetailIds)
        ..add(created.id);
      emit(
        state.copyWith(
          status: ClassworkStatus.loaded,
          isSubmitting: false,
          hydratedDetailIds: Set<String>.unmodifiable(nextHydratedDetails),
          editorSuccess: true,
          lastMutation: const FieldUpdate<ClassworkMutationKind?>(
            ClassworkMutationKind.created,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onUpdateRequested(
    ClassworkUpdateAssignmentRequested event,
    Emitter<ClassworkState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));

    final result = await updateAssignmentUseCase(event.input);
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (updated) {
      final nextHydratedDetails = Set<String>.of(state.hydratedDetailIds)
        ..add(updated.id);
      emit(
        state.copyWith(
          isSubmitting: false,
          hydratedDetailIds: Set<String>.unmodifiable(nextHydratedDetails),
          editorSuccess: true,
          lastMutation: const FieldUpdate<ClassworkMutationKind?>(
            ClassworkMutationKind.updated,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  void _onUpdatedFromStream(
    ClassworkAssignmentsUpdatedFromStream event,
    Emitter<ClassworkState> emit,
  ) {
    final update = event.update;
    final nextSubs = Map<String, StudentAssignmentSubmission?>.of(
      state.mySubmissionsByAssignmentId,
    )..addAll(update.mySubmissionsByAssignmentId);
    emit(
      state.copyWith(
        status: ClassworkStatus.loaded,
        assignments: update.assignments,
        mySubmissionsByAssignmentId:
            Map<String, StudentAssignmentSubmission?>.unmodifiable(nextSubs),
      ),
    );
  }

  void _onCourseRemovedFromStream(
    ClassworkCourseRemovedFromStream event,
    Emitter<ClassworkState> emit,
  ) {
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    ClassworkFeedbackCleared event,
    Emitter<ClassworkState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
