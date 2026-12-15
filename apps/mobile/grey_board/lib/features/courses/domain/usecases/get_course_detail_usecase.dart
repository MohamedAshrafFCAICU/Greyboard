import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_detail.dart';
import '../repositories/i_course_repository.dart';

class GetCourseDetailUseCase {
  final ICourseRepository repository;

  const GetCourseDetailUseCase(this.repository);

  Future<Either<Failure, CourseDetail>> call(
    String courseId, {
    bool forceRefresh = false,
    bool? isArchivedHint,
  }) => repository.getCourseDetail(
    courseId,
    forceRefresh: forceRefresh,
    isArchivedHint: isArchivedHint,
  );
}
