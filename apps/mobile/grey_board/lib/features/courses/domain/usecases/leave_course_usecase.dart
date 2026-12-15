import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_repository.dart';

class LeaveCourseUseCase {
  final ICourseRepository repository;

  const LeaveCourseUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId) =>
      repository.leaveCourse(courseId);
}
