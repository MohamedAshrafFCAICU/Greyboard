import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_gradebook.dart';
import '../entities/course_grades_inputs.dart';
import '../repositories/i_course_grades_repository.dart';

class AssignStudentGradeUseCase {
  final ICourseGradesRepository repository;

  const AssignStudentGradeUseCase(this.repository);

  Future<Either<Failure, CourseGradebookSnapshot>> call(
    AssignStudentGradeInput input,
  ) => repository.assignStudentGrade(input);
}
