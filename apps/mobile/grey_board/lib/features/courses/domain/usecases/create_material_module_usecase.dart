import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_content_inputs.dart';
import '../entities/material_module.dart';
import '../repositories/i_course_content_repository.dart';

class CreateMaterialModuleUseCase {
  final ICourseContentRepository repository;

  const CreateMaterialModuleUseCase(this.repository);

  Future<Either<Failure, MaterialModule>> call(CreateModuleInput input) =>
      repository.createModule(input);
}
