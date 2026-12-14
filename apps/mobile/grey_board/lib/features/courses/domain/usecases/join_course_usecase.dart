import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/join_course_result.dart';
import '../repositories/i_course_repository.dart';

class JoinCourseUseCase {
  final ICourseRepository repository;

  const JoinCourseUseCase(this.repository);

  Future<Either<Failure, JoinCourseResult>> call(JoinCourseInput input) {
    return repository.joinCourse(input);
  }
}
