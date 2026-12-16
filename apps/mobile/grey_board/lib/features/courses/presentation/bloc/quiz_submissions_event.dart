import 'package:equatable/equatable.dart';

import '../../domain/entities/course_quiz.dart';

enum QuizSubmissionFilter { all, graded, pending }

abstract class QuizSubmissionsEvent extends Equatable {
  const QuizSubmissionsEvent();

  @override
  List<Object?> get props => const [];
}

class QuizSubmissionsStarted extends QuizSubmissionsEvent {
  final bool forceRefresh;

  const QuizSubmissionsStarted({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class QuizSubmissionsSearchChanged extends QuizSubmissionsEvent {
  final String query;

  const QuizSubmissionsSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class QuizSubmissionsFilterChanged extends QuizSubmissionsEvent {
  final QuizSubmissionFilter filter;

  const QuizSubmissionsFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class QuizSubmissionDetailRequested extends QuizSubmissionsEvent {
  final String submissionId;
  final bool forceRefresh;

  const QuizSubmissionDetailRequested(
    this.submissionId, {
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [submissionId, forceRefresh];
}

class QuizSubmissionDetailCleared extends QuizSubmissionsEvent {
  const QuizSubmissionDetailCleared();
}

class QuizAnswerGradeSubmitted extends QuizSubmissionsEvent {
  final String submissionId;
  final String answerId;
  final double score;

  const QuizAnswerGradeSubmitted({
    required this.submissionId,
    required this.answerId,
    required this.score,
  });

  @override
  List<Object?> get props => [submissionId, answerId, score];
}

class QuizOverallGradeSubmitted extends QuizSubmissionsEvent {
  final String submissionId;
  final double score;

  const QuizOverallGradeSubmitted({
    required this.submissionId,
    required this.score,
  });

  @override
  List<Object?> get props => [submissionId, score];
}

class QuizGradesPublishRequested extends QuizSubmissionsEvent {
  const QuizGradesPublishRequested();
}

class QuizCheatingReportRequested extends QuizSubmissionsEvent {
  final String submissionId;

  const QuizCheatingReportRequested(this.submissionId);

  @override
  List<Object?> get props => [submissionId];
}

class QuizCheatingReportCleared extends QuizSubmissionsEvent {
  const QuizCheatingReportCleared();
}

class QuizSubmissionsSyncedFromStream extends QuizSubmissionsEvent {
  final CourseQuiz? updatedQuiz;

  const QuizSubmissionsSyncedFromStream(this.updatedQuiz);

  @override
  List<Object?> get props => [updatedQuiz];
}

class QuizSubmissionsCourseRemovedFromStream extends QuizSubmissionsEvent {
  const QuizSubmissionsCourseRemovedFromStream();
}

class QuizSubmissionsFeedbackCleared extends QuizSubmissionsEvent {
  const QuizSubmissionsFeedbackCleared();
}
