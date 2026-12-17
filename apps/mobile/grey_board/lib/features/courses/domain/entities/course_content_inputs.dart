import 'package:equatable/equatable.dart';

import 'attachment_upload_input.dart';
export 'attachment_upload_input.dart';

/// Pure-Dart cancellation signal bridged to Dio's `CancelToken` in Data layer.
class UploadCancelSignal {
  bool _isCancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _isCancelled;

  void addListener(void Function() listener) {
    if (_isCancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final snapshot = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final listener in snapshot) {
      listener();
    }
  }
}

class CreateModuleInput extends Equatable {
  final String courseId;
  final String name;
  final String? description;

  const CreateModuleInput({
    required this.courseId,
    required this.name,
    this.description,
  });

  @override
  List<Object?> get props => [courseId, name, description];
}

class UpdateModuleInput extends Equatable {
  final String courseId;
  final String moduleId;
  final String name;
  final String? description;

  const UpdateModuleInput({
    required this.courseId,
    required this.moduleId,
    required this.name,
    this.description,
  });

  @override
  List<Object?> get props => [courseId, moduleId, name, description];
}

class ReorderModulesInput extends Equatable {
  final String courseId;
  final List<String> moduleIds;

  const ReorderModulesInput({required this.courseId, required this.moduleIds});

  @override
  List<Object?> get props => [courseId, moduleIds];
}

class UploadMaterialInput extends Equatable {
  final String courseId;
  final String moduleId;
  final AttachmentUploadInput file;
  final bool isDownloadable;
  final bool isScreenProtected;
  final void Function(int sent, int total)? onSendProgress;
  final UploadCancelSignal? cancelSignal;

  const UploadMaterialInput({
    required this.courseId,
    required this.moduleId,
    required this.file,
    this.isDownloadable = false,
    this.isScreenProtected = false,
    this.onSendProgress,
    this.cancelSignal,
  });

  @override
  List<Object?> get props => [
    courseId,
    moduleId,
    file,
    isDownloadable,
    isScreenProtected,
  ];
}

class UpdateMaterialRestrictionsInput extends Equatable {
  final String courseId;
  final String moduleId;
  final String materialId;
  final bool isDownloadable;
  final bool isScreenProtected;

  const UpdateMaterialRestrictionsInput({
    required this.courseId,
    required this.moduleId,
    required this.materialId,
    required this.isDownloadable,
    required this.isScreenProtected,
  });

  @override
  List<Object?> get props => [
    courseId,
    moduleId,
    materialId,
    isDownloadable,
    isScreenProtected,
  ];
}

class ReorderMaterialsInput extends Equatable {
  final String courseId;
  final String moduleId;
  final List<String> materialIds;

  const ReorderMaterialsInput({
    required this.courseId,
    required this.moduleId,
    required this.materialIds,
  });

  @override
  List<Object?> get props => [courseId, moduleId, materialIds];
}
