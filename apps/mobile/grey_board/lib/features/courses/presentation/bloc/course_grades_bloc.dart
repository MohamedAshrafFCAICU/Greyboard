import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_gradebook.dart';
import '../../domain/repositories/i_course_grades_repository.dart';
import '../../domain/usecases/assign_student_grade_usecase.dart';
import '../../domain/usecases/download_gradebook_usecase.dart';
import '../../domain/usecases/get_course_gradebook_usecase.dart';
import '../../domain/usecases/import_external_grades_usecase.dart';
import '../../domain/usecases/reorder_grade_items_usecase.dart';
import '../../domain/usecases/update_grade_item_total_points_usecase.dart';
import 'course_grades_event.dart';
import 'course_grades_state.dart';

class CourseGradesBlocParams {
  final String courseId;
  final bool? isStudentView;

  const CourseGradesBlocParams({required this.courseId, this.isStudentView});
}

class CourseGradesBloc extends Bloc<CourseGradesEvent, CourseGradesState> {
  final String courseId;
  final ICourseGradesRepository repository;
  final GetCourseGradebookUseCase getCourseGradebookUseCase;
  final AssignStudentGradeUseCase assignStudentGradeUseCase;
  final UpdateGradeItemTotalPointsUseCase updateGradeItemTotalPointsUseCase;
  final ReorderGradeItemsUseCase reorderGradeItemsUseCase;
  final ImportExternalGradesUseCase importExternalGradesUseCase;
  final DownloadGradebookUseCase downloadGradebookUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseGradebookSnapshot>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  CourseGradesBloc({
    required this.courseId,
    bool? initialIsStudentView,
    required this.repository,
    required this.getCourseGradebookUseCase,
    required this.assignStudentGradeUseCase,
    required this.updateGradeItemTotalPointsUseCase,
    required this.reorderGradeItemsUseCase,
    required this.importExternalGradesUseCase,
    required this.downloadGradebookUseCase,
  }) : super(
         _seedInitialState(
           repository,
           courseId,
           isStudentView: initialIsStudentView,
         ),
       ) {
    on<CourseGradesLoadRequested>(_onLoadRequested);
    on<CourseGradesViewModeChanged>(_onViewModeChanged);
    on<CourseGradesSearchChanged>(_onSearchChanged);
    on<CourseGradesExpansionToggled>(_onExpansionToggled);
    on<CourseGradesAssignScoreRequested>(_onAssignScoreRequested);
    on<CourseGradesUpdateTotalPointsRequested>(_onUpdateTotalPointsRequested);
    on<CourseGradesReorderRequested>(_onReorderRequested);
    on<CourseGradesImportExternalRequested>(_onImportExternalRequested);
    on<CourseGradesDownloadRequested>(_onDownloadRequested);
    on<CourseGradesExportCleared>(_onExportCleared);
    on<CourseGradesUpdatedFromStream>(_onUpdatedFromStream);
    on<CourseGradesRemovedFromStream>(_onRemovedFromStream);
    on<CourseGradesFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.gradesUpdates.listen((snapshot) {
      if (snapshot.courseId == courseId.trim()) {
        add(CourseGradesUpdatedFromStream(snapshot));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CourseGradesRemovedFromStream());
      }
    });
  }

  static CourseGradesState _seedInitialState(
    ICourseGradesRepository repository,
    String courseId, {
    bool? isStudentView,
  }) {
    final cached = repository.getCachedGradebookSync(
      courseId,
      isStudentView: isStudentView,
    );
    if (cached != null) {
      return CourseGradesState(
        status: CourseGradesStatus.loaded,
        snapshot: cached.snapshot,
      );
    }
    return const CourseGradesState();
  }

  Future<void> _onLoadRequested(
    CourseGradesLoadRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasMatchingRoleCache =
        state.hasVisibleContent && state.isStudentView == event.isStudentView;

    emit(
      hasMatchingRoleCache
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(
              status: CourseGradesStatus.loading,
              snapshot:
                  state.hasVisibleContent &&
                      state.isStudentView != event.isStudentView
                  ? const FieldUpdate<CourseGradebookSnapshot?>(null)
                  : null,
            ),
    );

    final result = await getCourseGradebookUseCase(
      courseId,
      isStudentView: event.isStudentView,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) => emit(
        state.withLoadFailure(failure, isForceRefresh: event.forceRefresh),
      ),
      (snapshot) {
        final validIds = <String>{
          ...snapshot.gradeItems.map((e) => e.gradeItemId),
          ...snapshot.students.map((e) => e.studentUserId),
        };
        final nextExpanded = state.expandedIds.where(validIds.contains).toSet();
        emit(
          state.copyWith(
            status: CourseGradesStatus.loaded,
            snapshot: FieldUpdate<CourseGradebookSnapshot?>(snapshot),
            expandedIds: Set<String>.unmodifiable(nextExpanded),
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onViewModeChanged(
    CourseGradesViewModeChanged event,
    Emitter<CourseGradesState> emit,
  ) {
    if (state.viewMode == event.viewMode) return;
    emit(state.copyWith(viewMode: event.viewMode));
  }

  void _onSearchChanged(
    CourseGradesSearchChanged event,
    Emitter<CourseGradesState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onExpansionToggled(
    CourseGradesExpansionToggled event,
    Emitter<CourseGradesState> emit,
  ) {
    final next = Set<String>.of(state.expandedIds);
    if (!next.add(event.id)) {
      next.remove(event.id);
    }
    emit(state.copyWith(expandedIds: Set<String>.unmodifiable(next)));
  }

  Future<void> _onAssignScoreRequested(
    CourseGradesAssignScoreRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    final key = '${event.input.studentUserId}::${event.input.gradeItemId}';
    if (state.isSubmitting || state.busyKeys.contains(key)) return;
    emit(
      state.copyWith(
        isSubmitting: true,
        busyKeys: Set<String>.unmodifiable({...state.busyKeys, key}),
      ),
    );

    final result = await assignStudentGradeUseCase(event.input);
    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyKeys)..remove(key),
    );
    result.fold(
      (f) => emit(
        state.withMutationFailure(f, busyKeys: nextBusy, isSubmitting: false),
      ),
      (snapshot) {
        final now = DateTime.now();
        emit(
          state.copyWith(
            status: CourseGradesStatus.loaded,
            snapshot: FieldUpdate<CourseGradebookSnapshot?>(snapshot),
            busyKeys: nextBusy,
            isSubmitting: false,
            lastMutation: const FieldUpdate<CourseGradesMutationKind?>(
              CourseGradesMutationKind.scoreAssigned,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onUpdateTotalPointsRequested(
    CourseGradesUpdateTotalPointsRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    final key = event.input.gradeItemId;
    if (state.isSubmitting || state.busyKeys.contains(key)) return;
    emit(
      state.copyWith(
        isSubmitting: true,
        busyKeys: Set<String>.unmodifiable({...state.busyKeys, key}),
      ),
    );

    final result = await updateGradeItemTotalPointsUseCase(event.input);
    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyKeys)..remove(key),
    );
    result.fold(
      (f) => emit(
        state.withMutationFailure(f, busyKeys: nextBusy, isSubmitting: false),
      ),
      (snapshot) {
        final now = DateTime.now();
        emit(
          state.copyWith(
            status: CourseGradesStatus.loaded,
            snapshot: FieldUpdate<CourseGradebookSnapshot?>(snapshot),
            busyKeys: nextBusy,
            isSubmitting: false,
            lastMutation: const FieldUpdate<CourseGradesMutationKind?>(
              CourseGradesMutationKind.totalPointsUpdated,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onReorderRequested(
    CourseGradesReorderRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));

    final result = await reorderGradeItemsUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isSubmitting: false)),
      (snapshot) {
        final now = DateTime.now();
        emit(
          state.copyWith(
            status: CourseGradesStatus.loaded,
            snapshot: FieldUpdate<CourseGradebookSnapshot?>(snapshot),
            isSubmitting: false,
            lastMutation: const FieldUpdate<CourseGradesMutationKind?>(
              CourseGradesMutationKind.itemsReordered,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onImportExternalRequested(
    CourseGradesImportExternalRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));

    final result = await importExternalGradesUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isSubmitting: false)),
      (snapshot) {
        final now = DateTime.now();
        emit(
          state.copyWith(
            status: CourseGradesStatus.loaded,
            snapshot: FieldUpdate<CourseGradebookSnapshot?>(snapshot),
            isSubmitting: false,
            lastMutation: const FieldUpdate<CourseGradesMutationKind?>(
              CourseGradesMutationKind.externalGradesImported,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onDownloadRequested(
    CourseGradesDownloadRequested event,
    Emitter<CourseGradesState> emit,
  ) async {
    if (state.isExporting) return;
    emit(state.copyWith(isExporting: true));

    final result = await downloadGradebookUseCase(courseId);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isExporting: false)),
      (bytes) => emit(
        state.copyWith(
          isExporting: false,
          exportedBytes: FieldUpdate<Uint8List?>(bytes),
          exportTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          actionError: const FieldUpdate<String?>(null),
          actionErrorCode: const FieldUpdate<String?>(null),
        ),
      ),
    );
  }

  void _onExportCleared(
    CourseGradesExportCleared event,
    Emitter<CourseGradesState> emit,
  ) {
    emit(
      state.copyWith(
        exportedBytes: const FieldUpdate<Uint8List?>(null),
        exportTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  void _onUpdatedFromStream(
    CourseGradesUpdatedFromStream event,
    Emitter<CourseGradesState> emit,
  ) {
    emit(
      state.copyWith(
        status: CourseGradesStatus.loaded,
        snapshot: FieldUpdate<CourseGradebookSnapshot?>(event.snapshot),
      ),
    );
  }

  void _onRemovedFromStream(
    CourseGradesRemovedFromStream event,
    Emitter<CourseGradesState> emit,
  ) {
    emit(state.copyWith(accessRevoked: true));
  }

  void _onFeedbackCleared(
    CourseGradesFeedbackCleared event,
    Emitter<CourseGradesState> emit,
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
