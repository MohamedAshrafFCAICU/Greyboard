import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_assignment.dart';
import '../entities/course_assignment_inputs.dart';
import '../repositories/i_course_assignments_repository.dart';

class CreateAssignmentUseCase {
  final ICourseAssignmentsRepository repository;

  const CreateAssignmentUseCase(this.repository);

  Future<Either<Failure, CourseAssignment>> call(CreateAssignmentInput input) =>
      repository.createAssignment(input);
}
