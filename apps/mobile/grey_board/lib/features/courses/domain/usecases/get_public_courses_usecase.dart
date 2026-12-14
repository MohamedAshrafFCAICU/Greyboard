import 'package:dartz/dartz.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/models/paginated_result.dart';
import '../entities/course_summary.dart';
import '../repositories/i_course_repository.dart';

class GetPublicCoursesUseCase {
  final ICourseRepository repository;

  const GetPublicCoursesUseCase(this.repository);

  Future<Either<Failure, PaginatedResult<CourseSummary>>> call({
    String? search,
    int pageIndex = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) {
    return repository.getPublicCourses(
      search: search,
      pageIndex: pageIndex,
      pageSize: pageSize,
    );
  }
}
