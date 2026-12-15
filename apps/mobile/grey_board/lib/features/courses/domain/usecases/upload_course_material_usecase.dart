import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/course_material.dart';
import '../repositories/i_course_content_repository.dart';

class UploadCourseMaterialUseCase {
  final ICourseContentRepository repository;

  const UploadCourseMaterialUseCase(this.repository);

  Future<Either<Failure, CourseMaterial>> call(UploadMaterialInput input) =>
      repository.uploadMaterial(input);
}
