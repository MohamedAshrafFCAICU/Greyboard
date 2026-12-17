import 'package:equatable/equatable.dart';

import '../../domain/entities/course_content_inputs.dart';
import '../../domain/entities/material_module.dart';

abstract class CourseContentEvent extends Equatable {
  const CourseContentEvent();

  @override
  List<Object?> get props => [];
}

class CourseContentLoadRequested extends CourseContentEvent {
  final bool forceRefresh;

  const CourseContentLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CourseContentModuleExpansionToggled extends CourseContentEvent {
  final String moduleId;

  const CourseContentModuleExpansionToggled(this.moduleId);

  @override
  List<Object?> get props => [moduleId];
}

class CourseContentCreateModuleRequested extends CourseContentEvent {
  final String name;
  final String? description;

  const CourseContentCreateModuleRequested({
    required this.name,
    this.description,
  });

  @override
  List<Object?> get props => [name, description];
}

class CourseContentUpdateModuleRequested extends CourseContentEvent {
  final String moduleId;
  final String name;
  final String? description;

  const CourseContentUpdateModuleRequested({
    required this.moduleId,
    required this.name,
    this.description,
  });

  @override
  List<Object?> get props => [moduleId, name, description];
}

class CourseContentDeleteModuleRequested extends CourseContentEvent {
  final String moduleId;

  const CourseContentDeleteModuleRequested(this.moduleId);

  @override
  List<Object?> get props => [moduleId];
}

class CourseContentModulesReordered extends CourseContentEvent {
  final List<String> orderedModuleIds;

  const CourseContentModulesReordered(this.orderedModuleIds);

  @override
  List<Object?> get props => [orderedModuleIds];
}

class CourseContentUploadMaterialRequested extends CourseContentEvent {
  final String moduleId;
  final AttachmentUploadInput file;
  final bool isDownloadable;
  final bool isScreenProtected;
  final UploadCancelSignal? cancelSignal;

  const CourseContentUploadMaterialRequested({
    required this.moduleId,
    required this.file,
    this.isDownloadable = false,
    this.isScreenProtected = false,
    this.cancelSignal,
  });

  @override
  List<Object?> get props => [
    moduleId,
    file,
    isDownloadable,
    isScreenProtected,
  ];
}

class CourseContentUpdateMaterialRestrictionsRequested
    extends CourseContentEvent {
  final String moduleId;
  final String materialId;
  final bool isDownloadable;
  final bool isScreenProtected;

  const CourseContentUpdateMaterialRestrictionsRequested({
    required this.moduleId,
    required this.materialId,
    required this.isDownloadable,
    required this.isScreenProtected,
  });

  @override
  List<Object?> get props => [
    moduleId,
    materialId,
    isDownloadable,
    isScreenProtected,
  ];
}

class CourseContentUploadProgressChanged extends CourseContentEvent {
  final double progress;

  const CourseContentUploadProgressChanged(this.progress);

  @override
  List<Object?> get props => [progress];
}

class CourseContentDeleteMaterialRequested extends CourseContentEvent {
  final String moduleId;
  final String materialId;

  const CourseContentDeleteMaterialRequested({
    required this.moduleId,
    required this.materialId,
  });

  @override
  List<Object?> get props => [moduleId, materialId];
}

class CourseContentMaterialsReordered extends CourseContentEvent {
  final String moduleId;
  final List<String> orderedMaterialIds;

  const CourseContentMaterialsReordered({
    required this.moduleId,
    required this.orderedMaterialIds,
  });

  @override
  List<Object?> get props => [moduleId, orderedMaterialIds];
}

class CourseContentUpdatedFromStream extends CourseContentEvent {
  final List<MaterialModule> modules;

  const CourseContentUpdatedFromStream(this.modules);

  @override
  List<Object?> get props => [modules];
}

class CourseContentCourseRemovedFromStream extends CourseContentEvent {
  const CourseContentCourseRemovedFromStream();
}

class CourseContentFeedbackCleared extends CourseContentEvent {
  const CourseContentFeedbackCleared();
}
