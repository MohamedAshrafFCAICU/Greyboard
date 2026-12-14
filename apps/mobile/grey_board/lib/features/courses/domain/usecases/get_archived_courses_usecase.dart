import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_summary.dart';
import '../repositories/i_course_repository.dart';

class GetArchivedCoursesUseCase {
  final ICourseRepository repository;

  const GetArchivedCoursesUseCase(this.repository);

  Future<Either<Failure, List<CourseSummary>>> call({
    String? search,
    bool forceRefresh = false,
  }) {
    return repository.getArchivedCourses(
      search: search,
      forceRefresh: forceRefresh,
    );
  }
}
