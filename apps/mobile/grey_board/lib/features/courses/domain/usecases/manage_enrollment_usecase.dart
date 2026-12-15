import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../entities/course_people_inputs.dart';
import '../repositories/i_course_people_repository.dart';

class ManageEnrollmentUseCase {
  final ICoursePeopleRepository repository;

  const ManageEnrollmentUseCase(this.repository);

  Future<Either<Failure, CoursePeopleSnapshot>> call(
    ManageEnrollmentInput input,
  ) => repository.manageEnrollment(input);
}
