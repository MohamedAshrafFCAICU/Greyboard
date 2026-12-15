import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_content_repository.dart';

class DeleteMaterialModuleUseCase {
  final ICourseContentRepository repository;

  const DeleteMaterialModuleUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String moduleId) =>
      repository.deleteModule(courseId, moduleId);
}
