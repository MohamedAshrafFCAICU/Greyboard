import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_detail.dart';
import '../repositories/i_course_repository.dart';

/// Archives a course as its Creator (`POST /api/course/{id}/archive`).
class ArchiveCourseUseCase {
  final ICourseRepository repository;

  const ArchiveCourseUseCase(this.repository);

  Future<Either<Failure, CourseDetail>> call(String courseId) =>
      repository.archiveCourse(courseId);
}
