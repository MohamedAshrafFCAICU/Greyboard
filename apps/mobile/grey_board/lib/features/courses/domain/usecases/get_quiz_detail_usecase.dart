import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz.dart';
import '../repositories/i_course_quizzes_repository.dart';

class GetQuizDetailUseCase {
  final ICourseQuizzesRepository repository;

  const GetQuizDetailUseCase(this.repository);

  Future<Either<Failure, QuizDetail>> call(String courseId, String quizId) =>
      repository.getQuizDetail(courseId, quizId);
}
