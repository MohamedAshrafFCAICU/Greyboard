import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_assignments_repository.dart';

class PublishAssignmentGradesUseCase {
  final ICourseAssignmentsRepository repository;

  const PublishAssignmentGradesUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String assignmentId) =>
      repository.publishGrades(courseId, assignmentId);
}
