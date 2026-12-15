import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../entities/course_people_inputs.dart';
import '../repositories/i_course_people_repository.dart';

class RespondToEnrollmentsBulkUseCase {
  final ICoursePeopleRepository repository;

  const RespondToEnrollmentsBulkUseCase(this.repository);

  Future<
    Either<
      Failure,
      ({CoursePeopleSnapshot snapshot, BulkEnrollmentRespondResult result})
    >
  >
  call(RespondToEnrollmentsBulkInput input) =>
      repository.respondToEnrollmentsBulk(input);
}
