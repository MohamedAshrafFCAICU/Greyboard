import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_gradebook.dart';
import '../entities/course_grades_inputs.dart';
import '../repositories/i_course_grades_repository.dart';

class ImportExternalGradesUseCase {
  final ICourseGradesRepository repository;

  const ImportExternalGradesUseCase(this.repository);

  Future<Either<Failure, CourseGradebookSnapshot>> call(
    ImportExternalGradesInput input,
  ) => repository.importExternalGrades(input);
}
