import 'package:equatable/equatable.dart';

/// Input payload for `PUT /api/course/{cId}/quiz/{qId}/submissions/{sId}/answers/{aId}/grade`.
class GradeQuizQuestionAnswerInput extends Equatable {
  final String courseId;
  final String quizId;
  final String submissionId;
  final String answerId;
  final double score;

  const GradeQuizQuestionAnswerInput({
    required this.courseId,
    required this.quizId,
    required this.submissionId,
    required this.answerId,
    required this.score,
  });

  @override
  List<Object?> get props => [courseId, quizId, submissionId, answerId, score];
}

/// Input payload for `PUT /api/course/{cId}/grades/quiz/{qId}/submissions/{sId}/grade`.
class GradeQuizSubmissionInput extends Equatable {
  final String courseId;
  final String quizId;
  final String submissionId;
  final double score;

  const GradeQuizSubmissionInput({
    required this.courseId,
    required this.quizId,
    required this.submissionId,
    required this.score,
  });

  @override
  List<Object?> get props => [courseId, quizId, submissionId, score];
}
