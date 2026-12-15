import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/course_material.dart';
import '../repositories/i_course_content_repository.dart';

class ReorderCourseMaterialsUseCase {
  final ICourseContentRepository repository;

  const ReorderCourseMaterialsUseCase(this.repository);

  Future<Either<Failure, List<CourseMaterial>>> call(
    ReorderMaterialsInput input,
  ) => repository.reorderMaterials(input);
}
