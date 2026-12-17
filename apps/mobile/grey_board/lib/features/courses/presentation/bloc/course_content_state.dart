import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/material_module.dart';

enum CourseContentStatus { initial, loading, loaded, error }

enum CourseContentMutationType {
  moduleCreated,
  moduleUpdated,
  moduleDeleted,
  materialUploaded,
  materialRestrictionsUpdated,
  materialDeleted,
}

enum CourseContentReorderErrorType { modules, materials }

class CourseContentState extends Equatable {
  final CourseContentStatus status;
  final List<MaterialModule> modules;
  final Set<String> expandedModuleIds;
  final Set<String> busyModuleIds;
  final Set<String> busyMaterialIds;
  final Set<String> reorderingModuleIds;
  final bool isRefreshing;
  final bool isSubmittingModule;
  final bool isUploadingMaterial;
  final double? uploadProgress;
  final bool isReorderingModules;
  final bool accessRevoked;
  final String? actionError;
  final String? actionErrorCode;
  final MediaInputErrorCode? mediaErrorCode;
  final CourseContentReorderErrorType? reorderErrorType;
  final Map<String, List<String>>? fieldErrors;
  final CourseContentMutationType? lastMutation;
  final DateTime? actionTimestamp;
  final DateTime? submitSuccessTimestamp;

  const CourseContentState({
    this.status = CourseContentStatus.initial,
    this.modules = const <MaterialModule>[],
    this.expandedModuleIds = const <String>{},
    this.busyModuleIds = const <String>{},
    this.busyMaterialIds = const <String>{},
    this.reorderingModuleIds = const <String>{},
    this.isRefreshing = false,
    this.isSubmittingModule = false,
    this.isUploadingMaterial = false,
    this.uploadProgress,
    this.isReorderingModules = false,
    this.accessRevoked = false,
    this.actionError,
    this.actionErrorCode,
    this.mediaErrorCode,
    this.reorderErrorType,
    this.fieldErrors,
    this.lastMutation,
    this.actionTimestamp,
    this.submitSuccessTimestamp,
  });

  bool get hasVisibleContent =>
      status == CourseContentStatus.loaded || modules.isNotEmpty;

  CourseContentState clearedFeedback() => copyWith(
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    mediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
    reorderErrorType: const FieldUpdate<CourseContentReorderErrorType?>(null),
    fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
    lastMutation: const FieldUpdate<CourseContentMutationType?>(null),
  );

  CourseContentState copyWith({
    CourseContentStatus? status,
    List<MaterialModule>? modules,
    Set<String>? expandedModuleIds,
    Set<String>? busyModuleIds,
    Set<String>? busyMaterialIds,
    Set<String>? reorderingModuleIds,
    bool? isRefreshing,
    bool? isSubmittingModule,
    bool? isUploadingMaterial,
    FieldUpdate<double?>? uploadProgress,
    bool? isReorderingModules,
    bool? accessRevoked,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<MediaInputErrorCode?>? mediaErrorCode,
    FieldUpdate<CourseContentReorderErrorType?>? reorderErrorType,
    FieldUpdate<Map<String, List<String>>?>? fieldErrors,
    FieldUpdate<CourseContentMutationType?>? lastMutation,
    FieldUpdate<DateTime?>? actionTimestamp,
    FieldUpdate<DateTime?>? submitSuccessTimestamp,
  }) {
    return CourseContentState(
      status: status ?? this.status,
      modules: modules ?? this.modules,
      expandedModuleIds: expandedModuleIds ?? this.expandedModuleIds,
      busyModuleIds: busyModuleIds ?? this.busyModuleIds,
      busyMaterialIds: busyMaterialIds ?? this.busyMaterialIds,
      reorderingModuleIds: reorderingModuleIds ?? this.reorderingModuleIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmittingModule: isSubmittingModule ?? this.isSubmittingModule,
      isUploadingMaterial: isUploadingMaterial ?? this.isUploadingMaterial,
      uploadProgress: uploadProgress != null
          ? uploadProgress.value
          : this.uploadProgress,
      isReorderingModules: isReorderingModules ?? this.isReorderingModules,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      mediaErrorCode: mediaErrorCode != null
          ? mediaErrorCode.value
          : this.mediaErrorCode,
      reorderErrorType: reorderErrorType != null
          ? reorderErrorType.value
          : this.reorderErrorType,
      fieldErrors: fieldErrors != null ? fieldErrors.value : this.fieldErrors,
      lastMutation: lastMutation != null
          ? lastMutation.value
          : this.lastMutation,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
      submitSuccessTimestamp: submitSuccessTimestamp != null
          ? submitSuccessTimestamp.value
          : this.submitSuccessTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    status,
    modules,
    expandedModuleIds,
    busyModuleIds,
    busyMaterialIds,
    reorderingModuleIds,
    isRefreshing,
    isSubmittingModule,
    isUploadingMaterial,
    uploadProgress,
    isReorderingModules,
    accessRevoked,
    actionError,
    actionErrorCode,
    mediaErrorCode,
    reorderErrorType,
    fieldErrors,
    lastMutation,
    actionTimestamp,
    submitSuccessTimestamp,
  ];
}
