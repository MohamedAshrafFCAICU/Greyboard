import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz_inputs.dart';
import '../repositories/i_course_quizzes_repository.dart';

class SubmitQuizUseCase {
  final ICourseQuizzesRepository repository;

  const SubmitQuizUseCase(this.repository);

  Future<Either<Failure, Unit>> call(SubmitQuizInput input) =>
      repository.submitQuiz(input);
}
