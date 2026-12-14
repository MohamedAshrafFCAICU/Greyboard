import 'package:dartz/dartz.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/models/paginated_result.dart';
import '../entities/course_cache_snapshot.dart';
import '../entities/course_summary.dart';
import '../entities/create_course_input.dart';
import '../entities/create_course_result.dart';
import '../entities/join_course_result.dart';

/// Domain repository contract for Active Courses, Archived Courses,
/// Public Course Catalog, Course Creation, and Joining.
abstract class ICourseRepository {
  /// Synchronous 0ms cache read for active enrolled courses (`courses_box`).
  CourseCacheSnapshot? getCachedEnrolledSync();

  /// Synchronous 0ms cache read for archived courses (`archived_courses_box`).
  CourseCacheSnapshot? getCachedArchivedSync();

  Stream<List<CourseSummary>> get enrolledCoursesUpdates;

  Stream<List<CourseSummary>> get archivedCoursesUpdates;

  Future<Either<Failure, List<CourseSummary>>> getEnrolledCourses({
    String? search,
    bool forceRefresh = false,
  });

  Future<Either<Failure, List<CourseSummary>>> getArchivedCourses({
    String? search,
    bool forceRefresh = false,
  });

  /// Online-only paginated public catalog (`GET /api/course/public`).
  Future<Either<Failure, PaginatedResult<CourseSummary>>> getPublicCourses({
    String? search,
    int pageIndex = 1,
    int pageSize = AppConstants.defaultPageSize,
  });

  Future<Either<Failure, CreateCourseResult>> createCourse(
    CreateCourseInput input,
  );

  Future<Either<Failure, JoinCourseResult>> joinCourse(JoinCourseInput input);

  Future<void> purgeCourseCache(String courseId);

  void resetHydration();
}
