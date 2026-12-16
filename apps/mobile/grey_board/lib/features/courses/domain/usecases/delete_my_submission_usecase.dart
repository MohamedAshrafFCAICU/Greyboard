import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_assignments_repository.dart';

class DeleteMySubmissionUseCase {
  final ICourseAssignmentsRepository repository;

  const DeleteMySubmissionUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String assignmentId) =>
      repository.deleteMySubmission(courseId, assignmentId);
}
