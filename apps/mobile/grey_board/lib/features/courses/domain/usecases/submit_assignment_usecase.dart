import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../entities/course_assignment_inputs.dart';
import '../repositories/i_course_assignments_repository.dart';

class SubmitAssignmentUseCase {
  final ICourseAssignmentsRepository repository;

  const SubmitAssignmentUseCase(this.repository);

  Future<Either<Failure, StudentAssignmentSubmission>> call(
    SubmitAssignmentInput input,
  ) => repository.submitAssignment(input);
}
