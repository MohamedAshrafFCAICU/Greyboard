import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_assignments_repository.dart';

class DeleteAssignmentUseCase {
  final ICourseAssignmentsRepository repository;

  const DeleteAssignmentUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String assignmentId) =>
      repository.deleteAssignment(courseId, assignmentId);
}
