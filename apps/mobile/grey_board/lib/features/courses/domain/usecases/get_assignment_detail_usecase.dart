import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_assignment.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetAssignmentDetailUseCase {
  final ICourseAssignmentsRepository repository;

  const GetAssignmentDetailUseCase(this.repository);

  Future<Either<Failure, CourseAssignment>> call(
    String courseId,
    String assignmentId,
  ) => repository.getAssignmentDetail(courseId, assignmentId);
}
