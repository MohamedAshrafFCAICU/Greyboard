import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_assignment_inputs.dart';
import '../repositories/i_course_assignments_repository.dart';

class UpdatePlagiarismStatusUseCase {
  final ICourseAssignmentsRepository repository;

  const UpdatePlagiarismStatusUseCase(this.repository);

  Future<Either<Failure, Unit>> call(UpdatePlagiarismStatusInput input) =>
      repository.updatePlagiarismStatus(input);
}
