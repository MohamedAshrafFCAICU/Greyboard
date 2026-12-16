import 'package:equatable/equatable.dart';

import 'attachment_upload_input.dart';
import 'course_quiz.dart';

/// Pure-Dart option draft inside [QuizQuestionInput].
class QuizOptionInput extends Equatable {
  final int orderIndex;
  final String optionText;
  final bool isCorrect;

  const QuizOptionInput({
    required this.orderIndex,
    required this.optionText,
    this.isCorrect = false,
  });

  @override
  List<Object?> get props => [orderIndex, optionText, isCorrect];
}

/// Pure-Dart question draft for `POST` / `PUT /api/courses/{courseId}/quizzes`.
class QuizQuestionInput extends Equatable {
  final int orderIndex;
  final QuizQuestionType questionType;
  final double points;
  final String questionText;
  final String? attachmentPath;
  final AttachmentUploadInput? imageFile;
  final int? correctOptionIndex;
  final String? correctAnswer;
  final List<QuizOptionInput> options;

  const QuizQuestionInput({
    required this.orderIndex,
    required this.questionType,
    required this.points,
    required this.questionText,
    this.attachmentPath,
    this.imageFile,
    this.correctOptionIndex,
    this.correctAnswer,
    this.options = const <QuizOptionInput>[],
  });

  @override
  List<Object?> get props => [
    orderIndex,
    questionType,
    points,
    questionText,
    attachmentPath,
    imageFile,
    correctOptionIndex,
    correctAnswer,
    options,
  ];
}

/// Input payload for `POST /api/courses/{courseId}/quizzes`.
class CreateQuizInput extends Equatable {
  final String courseId;
  final String title;
  final String? description;
  final DateTime startDateTimeUtc;
  final int durationMinutes;
  final double totalPoints;
  final QuizType quizType;
  final bool randomizeQuestions;
  final bool showCorrectAnswers;
  final bool enableAutoGradingForWrittenQuestions;
  final bool enableCheatDetection;
  final List<QuizQuestionInput> questions;

  const CreateQuizInput({
    required this.courseId,
    required this.title,
    this.description,
    required this.startDateTimeUtc,
    required this.durationMinutes,
    required this.totalPoints,
    required this.quizType,
    this.randomizeQuestions = false,
    this.showCorrectAnswers = false,
    this.enableAutoGradingForWrittenQuestions = false,
    this.enableCheatDetection = false,
    required this.questions,
  });

  @override
  List<Object?> get props => [
    courseId,
    title,
    description,
    startDateTimeUtc,
    durationMinutes,
    totalPoints,
    quizType,
    randomizeQuestions,
    showCorrectAnswers,
    enableAutoGradingForWrittenQuestions,
    enableCheatDetection,
    questions,
  ];
}

/// Input payload for `PUT /api/courses/{courseId}/quizzes`.
class UpdateQuizInput extends Equatable {
  final String courseId;
  final String quizId;
  final String title;
  final String? description;
  final DateTime startDateTimeUtc;
  final int durationMinutes;
  final double totalPoints;
  final QuizType quizType;
  final bool randomizeQuestions;
  final bool showCorrectAnswers;
  final bool enableAutoGradingForWrittenQuestions;
  final bool enableCheatDetection;
  final List<QuizQuestionInput> questions;

  const UpdateQuizInput({
    required this.courseId,
    required this.quizId,
    required this.title,
    this.description,
    required this.startDateTimeUtc,
    required this.durationMinutes,
    required this.totalPoints,
    required this.quizType,
    this.randomizeQuestions = false,
    this.showCorrectAnswers = false,
    this.enableAutoGradingForWrittenQuestions = false,
    this.enableCheatDetection = false,
    required this.questions,
  });

  @override
  List<Object?> get props => [
    courseId,
    quizId,
    title,
    description,
    startDateTimeUtc,
    durationMinutes,
    totalPoints,
    quizType,
    randomizeQuestions,
    showCorrectAnswers,
    enableAutoGradingForWrittenQuestions,
    enableCheatDetection,
    questions,
  ];
}

/// Pure-Dart answer payload inside [SubmitQuizInput].
class QuizAnswerInput extends Equatable {
  final String questionId;
  final int? chosenOptionIndex;
  final String? textAnswer;

  const QuizAnswerInput({
    required this.questionId,
    this.chosenOptionIndex,
    this.textAnswer,
  });

  bool get hasAnswer =>
      chosenOptionIndex != null ||
      (textAnswer != null && textAnswer!.trim().isNotEmpty);

  @override
  List<Object?> get props => [questionId, chosenOptionIndex, textAnswer];
}

/// Input payload for `POST /api/courses/{courseId}/quizzes/{quizId}/submit`.
class SubmitQuizInput extends Equatable {
  final String courseId;
  final String quizId;
  final List<QuizAnswerInput> answers;
  final String? videoFilePath;

  const SubmitQuizInput({
    required this.courseId,
    required this.quizId,
    required this.answers,
    this.videoFilePath,
  });

  @override
  List<Object?> get props => [courseId, quizId, answers, videoFilePath];
}
