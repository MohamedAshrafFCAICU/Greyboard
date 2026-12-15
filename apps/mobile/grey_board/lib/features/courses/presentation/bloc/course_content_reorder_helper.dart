import 'package:collection/collection.dart';

import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';

/// Pure-Dart helpers for optimistic module/material reordering in
/// [CourseContentBloc].
class CourseContentReorderHelper {
  const CourseContentReorderHelper._();

  static List<MaterialModule>? buildOptimisticModules(
    List<MaterialModule> current,
    List<String> orderedModuleIds,
  ) {
    final byId = {for (final m in current) m.moduleId: m};
    final optimistic = <MaterialModule>[];
    for (var i = 0; i < orderedModuleIds.length; i++) {
      final mod = byId[orderedModuleIds[i]];
      if (mod != null) {
        optimistic.add(mod.copyWith(orderIndex: i + 1));
      }
    }
    return optimistic.length == current.length
        ? List<MaterialModule>.unmodifiable(optimistic)
        : null;
  }

  static List<MaterialModule>? buildOptimisticModuleMaterials(
    List<MaterialModule> current,
    String moduleId,
    List<String> orderedMaterialIds,
  ) {
    final targetModule = current.firstWhereOrNull(
      (m) => m.moduleId == moduleId,
    );
    if (targetModule == null) return null;

    final byId = {for (final mat in targetModule.materials) mat.id: mat};
    final optimisticMaterials = <CourseMaterial>[];
    for (var i = 0; i < orderedMaterialIds.length; i++) {
      final mat = byId[orderedMaterialIds[i]];
      if (mat != null) {
        optimisticMaterials.add(
          CourseMaterial(
            id: mat.id,
            moduleId: mat.moduleId,
            fileName: mat.fileName,
            filePath: mat.filePath,
            fileExtension: mat.fileExtension,
            fileSize: mat.fileSize,
            orderIndex: i + 1,
            createdOn: mat.createdOn,
          ),
        );
      }
    }
    if (optimisticMaterials.length != targetModule.materials.length) {
      return null;
    }

    return List<MaterialModule>.unmodifiable(
      current.map(
        (m) => m.moduleId == moduleId
            ? m.copyWith(
                materials: List<CourseMaterial>.unmodifiable(
                  optimisticMaterials,
                ),
              )
            : m,
      ),
    );
  }
}
