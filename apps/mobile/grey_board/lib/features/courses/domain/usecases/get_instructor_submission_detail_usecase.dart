import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetInstructorSubmissionDetailUseCase {
  final ICourseAssignmentsRepository repository;

  const GetInstructorSubmissionDetailUseCase(this.repository);

  Future<Either<Failure, InstructorSubmissionDetail>> call(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) => repository.getInstructorSubmissionDetail(
    courseId,
    assignmentId,
    submissionId,
    forceRefresh: forceRefresh,
  );
}
