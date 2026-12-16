import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_detail.dart';
import '../repositories/i_course_repository.dart';

/// Restores an archived course to active status (`POST /api/course/{id}/unarchive`).
class UnarchiveCourseUseCase {
  final ICourseRepository repository;

  const UnarchiveCourseUseCase(this.repository);

  Future<Either<Failure, CourseDetail>> call(String courseId) =>
      repository.unarchiveCourse(courseId);
}
