import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_assignment_inputs.dart';
import '../repositories/i_course_assignments_repository.dart';

class GradeAssignmentSubmissionUseCase {
  final ICourseAssignmentsRepository repository;

  const GradeAssignmentSubmissionUseCase(this.repository);

  Future<Either<Failure, Unit>> call(GradeAssignmentSubmissionInput input) =>
      repository.gradeSubmission(input);
}
