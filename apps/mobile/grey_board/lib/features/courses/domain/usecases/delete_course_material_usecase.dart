import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_content_repository.dart';

class DeleteCourseMaterialUseCase {
  final ICourseContentRepository repository;

  const DeleteCourseMaterialUseCase(this.repository);

  Future<Either<Failure, Unit>> call(
    String courseId,
    String moduleId,
    String materialId,
  ) => repository.deleteMaterial(courseId, moduleId, materialId);
}
