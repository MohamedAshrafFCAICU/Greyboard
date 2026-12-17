import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/course_material.dart';
import '../repositories/i_course_content_repository.dart';

class UpdateCourseMaterialRestrictionsUseCase {
  final ICourseContentRepository repository;

  const UpdateCourseMaterialRestrictionsUseCase(this.repository);

  Future<Either<Failure, CourseMaterial>> call(
    UpdateMaterialRestrictionsInput input,
  ) => repository.updateMaterialRestrictions(input);
}
