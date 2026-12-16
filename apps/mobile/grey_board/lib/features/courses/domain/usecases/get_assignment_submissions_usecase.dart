import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetAssignmentSubmissionsUseCase {
  final ICourseAssignmentsRepository repository;

  const GetAssignmentSubmissionsUseCase(this.repository);

  Future<Either<Failure, List<AssignmentSubmissionListItem>>> call(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  }) => repository.getAssignmentSubmissions(
    courseId,
    assignmentId,
    forceRefresh: forceRefresh,
  );
}
