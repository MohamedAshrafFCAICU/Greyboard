import 'package:equatable/equatable.dart';

import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';

abstract class QuizTakeEvent extends Equatable {
  const QuizTakeEvent();

  @override
  List<Object?> get props => const [];
}

class QuizTakeStarted extends QuizTakeEvent {
  final CourseDetail? initialCourse;
  final CourseQuiz? initialQuiz;

  const QuizTakeStarted({this.initialCourse, this.initialQuiz});

  @override
  List<Object?> get props => [initialCourse, initialQuiz];
}

class QuizTakeConsentAccepted extends QuizTakeEvent {
  const QuizTakeConsentAccepted();
}

class QuizTakeMcqAnswerSelected extends QuizTakeEvent {
  final String questionId;
  final int optionIndex;

  const QuizTakeMcqAnswerSelected({
    required this.questionId,
    required this.optionIndex,
  });

  @override
  List<Object?> get props => [questionId, optionIndex];
}

class QuizTakeWrittenAnswerChanged extends QuizTakeEvent {
  final String questionId;
  final String text;

  const QuizTakeWrittenAnswerChanged({
    required this.questionId,
    required this.text,
  });

  @override
  List<Object?> get props => [questionId, text];
}

class QuizTakeSubmitRequested extends QuizTakeEvent {
  final bool isAutoSubmit;

  const QuizTakeSubmitRequested({this.isAutoSubmit = false});

  @override
  List<Object?> get props => [isAutoSubmit];
}

class QuizTakeTimerTicked extends QuizTakeEvent {
  const QuizTakeTimerTicked();
}

class QuizTakeBackgroundDetected extends QuizTakeEvent {
  const QuizTakeBackgroundDetected();
}

class QuizTakeFeedbackCleared extends QuizTakeEvent {
  const QuizTakeFeedbackCleared();
}
