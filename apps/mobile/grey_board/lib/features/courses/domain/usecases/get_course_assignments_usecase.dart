import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_assignment.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetCourseAssignmentsUseCase {
  final ICourseAssignmentsRepository repository;

  const GetCourseAssignmentsUseCase(this.repository);

  Future<Either<Failure, List<CourseAssignment>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getAssignments(courseId, forceRefresh: forceRefresh);
}
