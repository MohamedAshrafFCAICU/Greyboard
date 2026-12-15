import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/delete_course_options.dart';
import '../repositories/i_course_repository.dart';

class DeleteCourseUseCase {
  final ICourseRepository repository;

  const DeleteCourseUseCase(this.repository);

  Future<Either<Failure, DeleteCourseResult>> call(
    String courseId,
    DeleteCourseOptions options,
  ) => repository.deleteCourse(courseId, options);
}
