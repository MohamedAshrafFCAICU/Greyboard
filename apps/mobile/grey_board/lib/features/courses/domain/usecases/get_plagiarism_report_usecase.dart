import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../repositories/i_course_assignments_repository.dart';

class GetPlagiarismReportUseCase {
  final ICourseAssignmentsRepository repository;

  const GetPlagiarismReportUseCase(this.repository);

  Future<Either<Failure, PlagiarismReport>> call(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) => repository.getPlagiarismReport(
    courseId,
    assignmentId,
    submissionId,
    forceRefresh: forceRefresh,
  );
}
