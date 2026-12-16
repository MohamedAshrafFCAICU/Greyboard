import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz_inputs.dart';
import '../repositories/i_course_quizzes_repository.dart';

class CreateQuizUseCase {
  final ICourseQuizzesRepository repository;

  const CreateQuizUseCase(this.repository);

  Future<Either<Failure, Unit>> call(CreateQuizInput input) =>
      repository.createQuiz(input);
}
