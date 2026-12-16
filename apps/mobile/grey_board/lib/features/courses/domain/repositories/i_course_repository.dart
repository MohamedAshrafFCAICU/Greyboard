import 'package:dartz/dartz.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/models/paginated_result.dart';
import '../entities/course_cache_snapshot.dart';
import '../entities/course_detail.dart';
import '../entities/course_summary.dart';
import '../entities/create_course_input.dart';
import '../entities/create_course_result.dart';
import '../entities/delete_course_options.dart';
import '../entities/join_course_result.dart';
import '../entities/update_course_input.dart';

/// Domain repository contract for Active Courses, Archived Courses,
/// Public Course Catalog, Course Creation, Joining, and Workspace Management.
abstract class ICourseRepository {
  /// Synchronous 0ms cache read for active enrolled courses (`courses_box`).
  CourseCacheSnapshot? getCachedEnrolledSync();

  /// Synchronous 0ms cache read for archived courses (`archived_courses_box`).
  CourseCacheSnapshot? getCachedArchivedSync();

  /// Synchronous 0ms cache read for a single course workspace (`course_details_box`).
  CourseDetail? getCachedCourseDetailSync(
    String courseId, {
    bool? isArchivedHint,
  });

  Stream<List<CourseSummary>> get enrolledCoursesUpdates;

  Stream<List<CourseSummary>> get archivedCoursesUpdates;

  Stream<CourseDetail> get courseDetailUpdates;

  Stream<String> get courseRemovedEvents;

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

  Future<Either<Failure, CourseDetail>> getCourseDetail(
    String courseId, {
    bool forceRefresh = false,
    bool? isArchivedHint,
  });

  Future<Either<Failure, CourseDetail>> updateCourse(UpdateCourseInput input);

  Future<Either<Failure, CourseDetail>> archiveCourse(String courseId);

  Future<Either<Failure, CourseDetail>> unarchiveCourse(String courseId);

  Future<Either<Failure, Unit>> leaveCourse(String courseId);

  Future<Either<Failure, DeleteCourseResult>> deleteCourse(
    String courseId,
    DeleteCourseOptions options,
  );

  Future<void> purgeCourseCache(String courseId);

  /// Updates `numberOfStudentsEnrolled` across local course caches and
  /// broadcasts the change to workspace & dashboard BLoCs without extra HTTP GETs.
  Future<void> syncCourseStudentCount(String courseId, int studentCount);

  void resetHydration();
}
