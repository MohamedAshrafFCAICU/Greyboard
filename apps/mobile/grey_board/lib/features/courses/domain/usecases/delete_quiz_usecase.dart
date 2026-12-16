import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_quizzes_repository.dart';

class DeleteQuizUseCase {
  final ICourseQuizzesRepository repository;

  const DeleteQuizUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String quizId) =>
      repository.deleteQuiz(courseId, quizId);
}
