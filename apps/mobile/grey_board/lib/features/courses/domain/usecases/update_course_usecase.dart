import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_detail.dart';
import '../entities/update_course_input.dart';
import '../repositories/i_course_repository.dart';

class UpdateCourseUseCase {
  final ICourseRepository repository;

  const UpdateCourseUseCase(this.repository);

  Future<Either<Failure, CourseDetail>> call(UpdateCourseInput input) =>
      repository.updateCourse(input);
}
