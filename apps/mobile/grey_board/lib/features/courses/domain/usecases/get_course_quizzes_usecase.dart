import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz.dart';
import '../repositories/i_course_quizzes_repository.dart';

class GetCourseQuizzesUseCase {
  final ICourseQuizzesRepository repository;

  const GetCourseQuizzesUseCase(this.repository);

  Future<Either<Failure, List<CourseQuiz>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getQuizzes(courseId, forceRefresh: forceRefresh);
}
