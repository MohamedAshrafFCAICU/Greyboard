import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz_inputs.dart';
import '../repositories/i_course_quizzes_repository.dart';

class UpdateQuizUseCase {
  final ICourseQuizzesRepository repository;

  const UpdateQuizUseCase(this.repository);

  Future<Either<Failure, Unit>> call(UpdateQuizInput input) =>
      repository.updateQuiz(input);
}
