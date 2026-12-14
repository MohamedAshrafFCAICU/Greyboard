import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_summary.dart';
import '../repositories/i_course_repository.dart';

class GetEnrolledCoursesUseCase {
  final ICourseRepository repository;

  const GetEnrolledCoursesUseCase(this.repository);

  Future<Either<Failure, List<CourseSummary>>> call({
    String? search,
    bool forceRefresh = false,
  }) {
    return repository.getEnrolledCourses(
      search: search,
      forceRefresh: forceRefresh,
    );
  }
}
