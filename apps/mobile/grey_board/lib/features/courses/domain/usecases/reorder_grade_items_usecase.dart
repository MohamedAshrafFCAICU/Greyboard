import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_gradebook.dart';
import '../entities/course_grades_inputs.dart';
import '../repositories/i_course_grades_repository.dart';

class ReorderGradeItemsUseCase {
  final ICourseGradesRepository repository;

  const ReorderGradeItemsUseCase(this.repository);

  Future<Either<Failure, CourseGradebookSnapshot>> call(
    ReorderGradeItemsInput input,
  ) => repository.reorderGradeItems(input);
}
