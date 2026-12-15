import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../entities/course_people_inputs.dart';
import '../repositories/i_course_people_repository.dart';

class RespondToEnrollmentUseCase {
  final ICoursePeopleRepository repository;

  const RespondToEnrollmentUseCase(this.repository);

  Future<Either<Failure, CoursePeopleSnapshot>> call(
    RespondToEnrollmentInput input,
  ) => repository.respondToEnrollment(input);
}
