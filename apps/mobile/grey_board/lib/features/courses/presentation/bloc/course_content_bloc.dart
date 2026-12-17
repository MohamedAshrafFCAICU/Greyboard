import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_content_inputs.dart';
import '../../domain/entities/material_module.dart';
import '../../domain/repositories/i_course_content_repository.dart';
import '../../domain/usecases/create_material_module_usecase.dart';
import '../../domain/usecases/delete_course_material_usecase.dart';
import '../../domain/usecases/delete_material_module_usecase.dart';
import '../../domain/usecases/get_course_content_usecase.dart';
import '../../domain/usecases/reorder_course_materials_usecase.dart';
import '../../domain/usecases/reorder_material_modules_usecase.dart';
import '../../domain/usecases/update_course_material_restrictions_usecase.dart';
import '../../domain/usecases/update_material_module_usecase.dart';
import '../../domain/usecases/upload_course_material_usecase.dart';
import 'course_content_event.dart';
import 'course_content_reorder_helper.dart';
import 'course_content_state.dart';

class CourseContentBlocParams {
  final String courseId;

  const CourseContentBlocParams({required this.courseId});
}

class CourseContentBloc extends Bloc<CourseContentEvent, CourseContentState> {
  final String courseId;
  final ICourseContentRepository repository;
  final GetCourseContentUseCase getCourseContentUseCase;
  final CreateMaterialModuleUseCase createModuleUseCase;
  final UpdateMaterialModuleUseCase updateModuleUseCase;
  final DeleteMaterialModuleUseCase deleteModuleUseCase;
  final ReorderMaterialModulesUseCase reorderModulesUseCase;
  final UploadCourseMaterialUseCase uploadMaterialUseCase;
  final UpdateCourseMaterialRestrictionsUseCase
  updateMaterialRestrictionsUseCase;
  final DeleteCourseMaterialUseCase deleteMaterialUseCase;
  final ReorderCourseMaterialsUseCase reorderMaterialsUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseContentCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  CourseContentBloc({
    required this.courseId,
    required this.repository,
    required this.getCourseContentUseCase,
    required this.createModuleUseCase,
    required this.updateModuleUseCase,
    required this.deleteModuleUseCase,
    required this.reorderModulesUseCase,
    required this.uploadMaterialUseCase,
    UpdateCourseMaterialRestrictionsUseCase? updateMaterialRestrictionsUseCase,
    required this.deleteMaterialUseCase,
    required this.reorderMaterialsUseCase,
  }) : updateMaterialRestrictionsUseCase =
           updateMaterialRestrictionsUseCase ??
           UpdateCourseMaterialRestrictionsUseCase(repository),
       super(_seedInitialState(repository: repository, courseId: courseId)) {
    on<CourseContentLoadRequested>(_onLoadRequested);
    on<CourseContentModuleExpansionToggled>(_onExpansionToggled);
    on<CourseContentCreateModuleRequested>(_onCreateModuleRequested);
    on<CourseContentUpdateModuleRequested>(_onUpdateModuleRequested);
    on<CourseContentDeleteModuleRequested>(_onDeleteModuleRequested);
    on<CourseContentModulesReordered>(_onModulesReordered);
    on<CourseContentUploadMaterialRequested>(_onUploadMaterialRequested);
    on<CourseContentUploadProgressChanged>(_onUploadProgressChanged);
    on<CourseContentUpdateMaterialRestrictionsRequested>(
      _onUpdateMaterialRestrictionsRequested,
    );
    on<CourseContentDeleteMaterialRequested>(_onDeleteMaterialRequested);
    on<CourseContentMaterialsReordered>(_onMaterialsReordered);
    on<CourseContentUpdatedFromStream>(_onUpdatedFromStream);
    on<CourseContentCourseRemovedFromStream>(_onCourseRemovedFromStream);
    on<CourseContentFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.contentUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        add(CourseContentUpdatedFromStream(update.items));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CourseContentCourseRemovedFromStream());
      }
    });
  }

  static CourseContentState _seedInitialState({
    required ICourseContentRepository repository,
    required String courseId,
  }) {
    final snapshot = repository.getCachedContentSync(courseId);
    if (snapshot != null) {
      return CourseContentState(
        status: CourseContentStatus.loaded,
        modules: snapshot.items,
      );
    }
    return const CourseContentState();
  }

  Future<void> _onLoadRequested(
    CourseContentLoadRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasVisible = state.hasVisibleContent;

    emit(
      hasVisible
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(
              status: CourseContentStatus.loading,
            ),
    );

    final result = await getCourseContentUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (hasVisible &&
            !event.forceRefresh &&
            failure.isPassiveConnectivityFailure) {
          emit(state.copyWith(isRefreshing: false));
          return;
        }
        emit(
          _applyFailure(
            state.copyWith(
              status: hasVisible ? state.status : CourseContentStatus.error,
              isRefreshing: false,
            ),
            failure,
          ),
        );
      },
      (modules) => emit(
        state.copyWith(
          status: CourseContentStatus.loaded,
          modules: modules,
          isRefreshing: false,
        ),
      ),
    );
  }

  void _onExpansionToggled(
    CourseContentModuleExpansionToggled event,
    Emitter<CourseContentState> emit,
  ) {
    final next = Set<String>.of(state.expandedModuleIds);
    if (!next.remove(event.moduleId)) {
      next.add(event.moduleId);
    }
    emit(state.copyWith(expandedModuleIds: next));
  }

  Future<void> _onCreateModuleRequested(
    CourseContentCreateModuleRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmittingModule: true));
    final result = await createModuleUseCase(
      CreateModuleInput(
        courseId: courseId,
        name: event.name,
        description: event.description,
      ),
    );
    result.fold(
      (failure) => emit(
        _applyFailure(state.copyWith(isSubmittingModule: false), failure),
      ),
      (created) => emit(
        state.copyWith(
          isSubmittingModule: false,
          expandedModuleIds: Set<String>.of(state.expandedModuleIds)
            ..add(created.moduleId),
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.moduleCreated,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          submitSuccessTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onUpdateModuleRequested(
    CourseContentUpdateModuleRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmittingModule: true));
    final result = await updateModuleUseCase(
      UpdateModuleInput(
        courseId: courseId,
        moduleId: event.moduleId,
        name: event.name,
        description: event.description,
      ),
    );
    result.fold(
      (failure) => emit(
        _applyFailure(state.copyWith(isSubmittingModule: false), failure),
      ),
      (_) => emit(
        state.copyWith(
          isSubmittingModule: false,
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.moduleUpdated,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          submitSuccessTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onDeleteModuleRequested(
    CourseContentDeleteModuleRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    if (state.busyModuleIds.contains(event.moduleId)) return;
    emit(
      state.clearedFeedback().copyWith(
        busyModuleIds: Set<String>.of(state.busyModuleIds)..add(event.moduleId),
      ),
    );

    final result = await deleteModuleUseCase(courseId, event.moduleId);
    final afterBusy = Set<String>.of(state.busyModuleIds)
      ..remove(event.moduleId);

    result.fold(
      (failure) => emit(
        _applyFailure(state.copyWith(busyModuleIds: afterBusy), failure),
      ),
      (_) => emit(
        state.copyWith(
          busyModuleIds: afterBusy,
          expandedModuleIds: Set<String>.of(state.expandedModuleIds)
            ..remove(event.moduleId),
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.moduleDeleted,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onModulesReordered(
    CourseContentModulesReordered event,
    Emitter<CourseContentState> emit,
  ) async {
    if (state.isReorderingModules || event.orderedModuleIds.isEmpty) return;

    final previous = List<MaterialModule>.of(state.modules);
    final optimistic = CourseContentReorderHelper.buildOptimisticModules(
      previous,
      event.orderedModuleIds,
    );
    if (optimistic == null) return;

    emit(
      state.clearedFeedback().copyWith(
        modules: optimistic,
        isReorderingModules: true,
      ),
    );

    final result = await reorderModulesUseCase(
      ReorderModulesInput(
        courseId: courseId,
        moduleIds: event.orderedModuleIds,
      ),
    );

    result.fold(
      (failure) => emit(
        _applyFailure(
          state.copyWith(
            modules: previous,
            isReorderingModules: false,
            reorderErrorType: const FieldUpdate<CourseContentReorderErrorType?>(
              CourseContentReorderErrorType.modules,
            ),
          ),
          failure,
        ),
      ),
      (updated) =>
          emit(state.copyWith(modules: updated, isReorderingModules: false)),
    );
  }

  Future<void> _onUploadMaterialRequested(
    CourseContentUploadMaterialRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    emit(
      state.clearedFeedback().copyWith(
        isUploadingMaterial: true,
        uploadProgress: const FieldUpdate<double?>(0.0),
      ),
    );

    final result = await uploadMaterialUseCase(
      UploadMaterialInput(
        courseId: courseId,
        moduleId: event.moduleId,
        file: event.file,
        isDownloadable: event.isDownloadable,
        isScreenProtected: event.isScreenProtected,
        cancelSignal: event.cancelSignal,
        onSendProgress: (sent, total) {
          if (total > 0 && !isClosed) {
            add(
              CourseContentUploadProgressChanged(
                (sent / total).clamp(0.0, 1.0),
              ),
            );
          }
        },
      ),
    );

    result.fold(
      (failure) {
        final base = state.copyWith(
          isUploadingMaterial: false,
          uploadProgress: const FieldUpdate<double?>(null),
        );
        emit(
          failure is AuthCancelledFailure ? base : _applyFailure(base, failure),
        );
      },
      (_) => emit(
        state.copyWith(
          isUploadingMaterial: false,
          uploadProgress: const FieldUpdate<double?>(null),
          expandedModuleIds: Set<String>.of(state.expandedModuleIds)
            ..add(event.moduleId),
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.materialUploaded,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          submitSuccessTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  void _onUploadProgressChanged(
    CourseContentUploadProgressChanged event,
    Emitter<CourseContentState> emit,
  ) {
    if (!state.isUploadingMaterial) return;
    emit(state.copyWith(uploadProgress: FieldUpdate<double?>(event.progress)));
  }

  Future<void> _onUpdateMaterialRestrictionsRequested(
    CourseContentUpdateMaterialRestrictionsRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    if (state.busyMaterialIds.contains(event.materialId)) return;
    emit(
      state.clearedFeedback().copyWith(
        busyMaterialIds: Set<String>.of(state.busyMaterialIds)
          ..add(event.materialId),
      ),
    );

    final result = await updateMaterialRestrictionsUseCase(
      UpdateMaterialRestrictionsInput(
        courseId: courseId,
        moduleId: event.moduleId,
        materialId: event.materialId,
        isDownloadable: event.isDownloadable,
        isScreenProtected: event.isScreenProtected,
      ),
    );
    final afterBusy = Set<String>.of(state.busyMaterialIds)
      ..remove(event.materialId);

    result.fold(
      (failure) => emit(
        _applyFailure(state.copyWith(busyMaterialIds: afterBusy), failure),
      ),
      (_) => emit(
        state.copyWith(
          busyMaterialIds: afterBusy,
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.materialRestrictionsUpdated,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          submitSuccessTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onDeleteMaterialRequested(
    CourseContentDeleteMaterialRequested event,
    Emitter<CourseContentState> emit,
  ) async {
    if (state.busyMaterialIds.contains(event.materialId)) return;
    emit(
      state.clearedFeedback().copyWith(
        busyMaterialIds: Set<String>.of(state.busyMaterialIds)
          ..add(event.materialId),
      ),
    );

    final result = await deleteMaterialUseCase(
      courseId,
      event.moduleId,
      event.materialId,
    );
    final afterBusy = Set<String>.of(state.busyMaterialIds)
      ..remove(event.materialId);

    result.fold(
      (failure) => emit(
        _applyFailure(state.copyWith(busyMaterialIds: afterBusy), failure),
      ),
      (_) => emit(
        state.copyWith(
          busyMaterialIds: afterBusy,
          lastMutation: const FieldUpdate<CourseContentMutationType?>(
            CourseContentMutationType.materialDeleted,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onMaterialsReordered(
    CourseContentMaterialsReordered event,
    Emitter<CourseContentState> emit,
  ) async {
    if (state.reorderingModuleIds.contains(event.moduleId) ||
        event.orderedMaterialIds.isEmpty) {
      return;
    }

    final previousModules = List<MaterialModule>.of(state.modules);
    final optimisticModules =
        CourseContentReorderHelper.buildOptimisticModuleMaterials(
          previousModules,
          event.moduleId,
          event.orderedMaterialIds,
        );
    if (optimisticModules == null) return;

    emit(
      state.clearedFeedback().copyWith(
        modules: optimisticModules,
        reorderingModuleIds: Set<String>.of(state.reorderingModuleIds)
          ..add(event.moduleId),
      ),
    );

    final result = await reorderMaterialsUseCase(
      ReorderMaterialsInput(
        courseId: courseId,
        moduleId: event.moduleId,
        materialIds: event.orderedMaterialIds,
      ),
    );
    final afterReordering = Set<String>.of(state.reorderingModuleIds)
      ..remove(event.moduleId);

    result.fold(
      (failure) => emit(
        _applyFailure(
          state.copyWith(
            modules: previousModules,
            reorderingModuleIds: afterReordering,
            reorderErrorType: const FieldUpdate<CourseContentReorderErrorType?>(
              CourseContentReorderErrorType.materials,
            ),
          ),
          failure,
        ),
      ),
      (_) => emit(state.copyWith(reorderingModuleIds: afterReordering)),
    );
  }

  void _onUpdatedFromStream(
    CourseContentUpdatedFromStream event,
    Emitter<CourseContentState> emit,
  ) {
    emit(
      state.copyWith(
        status: CourseContentStatus.loaded,
        modules: event.modules,
        isRefreshing: false,
      ),
    );
  }

  void _onCourseRemovedFromStream(
    CourseContentCourseRemovedFromStream event,
    Emitter<CourseContentState> emit,
  ) {
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    CourseContentFeedbackCleared event,
    Emitter<CourseContentState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  CourseContentState _applyFailure(CourseContentState base, Failure failure) {
    final now = FieldUpdate<DateTime?>(DateTime.now());
    if (failure is CourseAccessRevokedFailure) {
      return base.copyWith(
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: now,
      );
    }
    if (failure is MediaInputFailure) {
      return base.copyWith(
        mediaErrorCode: FieldUpdate<MediaInputErrorCode?>(failure.code),
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: now,
      );
    }
    if (failure is ValidationFailure) {
      return base.copyWith(
        actionError: FieldUpdate<String?>(failure.message),
        fieldErrors: FieldUpdate<Map<String, List<String>>?>(
          failure.fieldErrors,
        ),
        actionTimestamp: now,
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    return base.copyWith(
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: now,
    );
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
