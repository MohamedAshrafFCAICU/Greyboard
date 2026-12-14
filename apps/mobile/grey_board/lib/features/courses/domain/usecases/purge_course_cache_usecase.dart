import '../repositories/i_course_repository.dart';

class PurgeCourseCacheUseCase {
  final ICourseRepository repository;

  const PurgeCourseCacheUseCase(this.repository);

  Future<void> call(String courseId) {
    return repository.purgeCourseCache(courseId);
  }
}
