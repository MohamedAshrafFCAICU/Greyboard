import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/material_module.dart';
import '../repositories/i_course_content_repository.dart';

class ReorderMaterialModulesUseCase {
  final ICourseContentRepository repository;

  const ReorderMaterialModulesUseCase(this.repository);

  Future<Either<Failure, List<MaterialModule>>> call(
    ReorderModulesInput input,
  ) => repository.reorderModules(input);
}
