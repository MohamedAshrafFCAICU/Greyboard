import 'package:equatable/equatable.dart';

import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';

abstract class CourseQuizzesEvent extends Equatable {
  const CourseQuizzesEvent();

  @override
  List<Object?> get props => const [];
}

class CourseQuizzesLoadRequested extends CourseQuizzesEvent {
  final bool forceRefresh;

  const CourseQuizzesLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CourseQuizExpansionToggled extends CourseQuizzesEvent {
  final String quizId;

  const CourseQuizExpansionToggled(this.quizId);

  @override
  List<Object?> get props => [quizId];
}

class CourseQuizPrepareEditRequested extends CourseQuizzesEvent {
  final String quizId;

  const CourseQuizPrepareEditRequested(this.quizId);

  @override
  List<Object?> get props => [quizId];
}

class CourseQuizEditPromptConsumed extends CourseQuizzesEvent {
  const CourseQuizEditPromptConsumed();
}

class CourseQuizBackgroundDetailArrived extends CourseQuizzesEvent {
  final QuizDetail detail;

  const CourseQuizBackgroundDetailArrived(this.detail);

  @override
  List<Object?> get props => [detail];
}

class CourseQuizReviewRequested extends CourseQuizzesEvent {
  final String quizId;

  const CourseQuizReviewRequested(this.quizId);

  @override
  List<Object?> get props => [quizId];
}

class CourseQuizReviewConsumed extends CourseQuizzesEvent {
  const CourseQuizReviewConsumed();
}

class CourseQuizCreateRequested extends CourseQuizzesEvent {
  final CreateQuizInput input;

  const CourseQuizCreateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseQuizUpdateRequested extends CourseQuizzesEvent {
  final UpdateQuizInput input;

  const CourseQuizUpdateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseQuizDeleteRequested extends CourseQuizzesEvent {
  final String quizId;

  const CourseQuizDeleteRequested(this.quizId);

  @override
  List<Object?> get props => [quizId];
}

class CourseQuizzesUpdatedFromStream extends CourseQuizzesEvent {
  final CourseQuizzesCacheUpdate update;

  const CourseQuizzesUpdatedFromStream(this.update);

  @override
  List<Object?> get props => [update];
}

class CourseQuizzesCourseRemovedFromStream extends CourseQuizzesEvent {
  const CourseQuizzesCourseRemovedFromStream();
}

class CourseQuizzesFeedbackCleared extends CourseQuizzesEvent {
  const CourseQuizzesFeedbackCleared();
}
