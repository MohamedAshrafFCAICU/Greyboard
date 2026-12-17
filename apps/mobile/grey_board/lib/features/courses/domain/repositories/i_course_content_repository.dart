import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/course_material.dart';
import '../entities/material_module.dart';

class CourseContentCacheSnapshot extends Equatable {
  final List<MaterialModule> items;
  final bool isHydrated;

  const CourseContentCacheSnapshot({
    required this.items,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [items, isHydrated];
}

class CourseContentCacheUpdate extends Equatable {
  final String courseId;
  final List<MaterialModule> items;

  const CourseContentCacheUpdate({required this.courseId, required this.items});

  @override
  List<Object?> get props => [courseId, items];
}

abstract class ICourseContentRepository {
  CourseContentCacheSnapshot? getCachedContentSync(String courseId);

  Stream<CourseContentCacheUpdate> get contentUpdates;

  Stream<String> get courseRemovedEvents;

  Future<Either<Failure, List<MaterialModule>>> getModulesWithContent(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, MaterialModule>> createModule(CreateModuleInput input);

  Future<Either<Failure, MaterialModule>> updateModule(UpdateModuleInput input);

  Future<Either<Failure, Unit>> deleteModule(String courseId, String moduleId);

  Future<Either<Failure, List<MaterialModule>>> reorderModules(
    ReorderModulesInput input,
  );

  Future<Either<Failure, CourseMaterial>> uploadMaterial(
    UploadMaterialInput input,
  );

  Future<Either<Failure, CourseMaterial>> updateMaterialRestrictions(
    UpdateMaterialRestrictionsInput input,
  );

  Future<Either<Failure, Unit>> deleteMaterial(
    String courseId,
    String moduleId,
    String materialId,
  );

  Future<Either<Failure, List<CourseMaterial>>> reorderMaterials(
    ReorderMaterialsInput input,
  );

  void resetHydration();
}
