import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../repositories/i_course_people_repository.dart';

class GetCoursePeopleUseCase {
  final ICoursePeopleRepository repository;

  const GetCoursePeopleUseCase(this.repository);

  Future<Either<Failure, CoursePeopleSnapshot>> call(
    String courseId, {
    bool allowWaitlist = false,
    bool forceRefresh = false,
  }) => repository.getCoursePeople(
    courseId,
    allowWaitlist: allowWaitlist,
    forceRefresh: forceRefresh,
  );
}
