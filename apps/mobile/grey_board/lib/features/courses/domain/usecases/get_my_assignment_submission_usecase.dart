import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetMyAssignmentSubmissionUseCase {
  final ICourseAssignmentsRepository repository;

  const GetMyAssignmentSubmissionUseCase(this.repository);

  Future<Either<Failure, StudentAssignmentSubmission?>> call(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  }) => repository.getMySubmission(
    courseId,
    assignmentId,
    forceRefresh: forceRefresh,
  );
}
