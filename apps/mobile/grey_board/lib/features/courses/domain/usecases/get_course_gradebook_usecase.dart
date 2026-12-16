import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_gradebook.dart';
import '../repositories/i_course_grades_repository.dart';

class GetCourseGradebookUseCase {
  final ICourseGradesRepository repository;

  const GetCourseGradebookUseCase(this.repository);

  Future<Either<Failure, CourseGradebookSnapshot>> call(
    String courseId, {
    required bool isStudentView,
    bool forceRefresh = false,
  }) => repository.getCourseGradebook(
    courseId,
    isStudentView: isStudentView,
    forceRefresh: forceRefresh,
  );
}
