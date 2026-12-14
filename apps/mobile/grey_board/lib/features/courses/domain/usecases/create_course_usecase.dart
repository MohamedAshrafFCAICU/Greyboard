import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/create_course_input.dart';
import '../entities/create_course_result.dart';
import '../repositories/i_course_repository.dart';

class CreateCourseUseCase {
  final ICourseRepository repository;

  const CreateCourseUseCase(this.repository);

  Future<Either<Failure, CreateCourseResult>> call(CreateCourseInput input) {
    return repository.createCourse(input);
  }
}
