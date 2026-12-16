import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import 'assignment_submission.dart';
import 'course_quiz.dart';

/// Instructor list-row summary for `GET /api/courses/{cId}/quizzes/{qId}/submissions`.
class QuizSubmissionListItem extends Equatable {
  final String submissionId;
  final String studentFullName;
  final String? studentIdInCourse;
  final DateTime submissionDateTime;
  final GradingStatus gradingStatus;

  const QuizSubmissionListItem({
    required this.submissionId,
    required this.studentFullName,
    this.studentIdInCourse,
    required this.submissionDateTime,
    required this.gradingStatus,
  });

  bool get isGraded => gradingStatus == GradingStatus.graded;

  QuizSubmissionListItem copyWith({
    String? submissionId,
    String? studentFullName,
    FieldUpdate<String?>? studentIdInCourse,
    DateTime? submissionDateTime,
    GradingStatus? gradingStatus,
  }) {
    return QuizSubmissionListItem(
      submissionId: submissionId ?? this.submissionId,
      studentFullName: studentFullName ?? this.studentFullName,
      studentIdInCourse: studentIdInCourse != null
          ? studentIdInCourse.value
          : this.studentIdInCourse,
      submissionDateTime: submissionDateTime ?? this.submissionDateTime,
      gradingStatus: gradingStatus ?? this.gradingStatus,
    );
  }

  @override
  List<Object?> get props => [
    submissionId,
    studentFullName,
    studentIdInCourse,
    submissionDateTime,
    gradingStatus,
  ];
}

/// Option inside [QuizSubmissionQuestion].
class QuizSubmissionOption extends Equatable {
  final String optionId;
  final int orderIndex;
  final String optionText;
  final bool isCorrect;

  const QuizSubmissionOption({
    required this.optionId,
    required this.orderIndex,
    required this.optionText,
    required this.isCorrect,
  });

  @override
  List<Object?> get props => [optionId, orderIndex, optionText, isCorrect];
}

/// Student's recorded answer for a single question inside [QuizSubmissionDetail].
class QuizSubmissionAnswer extends Equatable {
  final String answerId;
  final int? chosenOptionIndex;
  final String? textAnswer;
  final bool? isCorrect;
  final double? score;

  const QuizSubmissionAnswer({
    required this.answerId,
    this.chosenOptionIndex,
    this.textAnswer,
    this.isCorrect,
    this.score,
  });

  QuizSubmissionAnswer copyWith({
    String? answerId,
    FieldUpdate<int?>? chosenOptionIndex,
    FieldUpdate<String?>? textAnswer,
    FieldUpdate<bool?>? isCorrect,
    FieldUpdate<double?>? score,
  }) {
    return QuizSubmissionAnswer(
      answerId: answerId ?? this.answerId,
      chosenOptionIndex: chosenOptionIndex != null
          ? chosenOptionIndex.value
          : this.chosenOptionIndex,
      textAnswer: textAnswer != null ? textAnswer.value : this.textAnswer,
      isCorrect: isCorrect != null ? isCorrect.value : this.isCorrect,
      score: score != null ? score.value : this.score,
    );
  }

  @override
  List<Object?> get props => [
    answerId,
    chosenOptionIndex,
    textAnswer,
    isCorrect,
    score,
  ];
}

/// Question + student response pair inside [QuizSubmissionDetail].
class QuizSubmissionQuestion extends Equatable {
  final String questionId;
  final int orderIndex;
  final QuizQuestionType questionType;
  final double points;
  final String questionText;
  final String? attachmentPath;
  final int? correctOptionIndex;
  final String? correctAnswer;
  final List<QuizSubmissionOption> options;
  final QuizSubmissionAnswer? studentAnswer;
  final double? score;

  const QuizSubmissionQuestion({
    required this.questionId,
    required this.orderIndex,
    required this.questionType,
    required this.points,
    required this.questionText,
    this.attachmentPath,
    this.correctOptionIndex,
    this.correctAnswer,
    this.options = const <QuizSubmissionOption>[],
    this.studentAnswer,
    this.score,
  });

  QuizSubmissionQuestion copyWith({
    FieldUpdate<QuizSubmissionAnswer?>? studentAnswer,
    FieldUpdate<double?>? score,
  }) {
    return QuizSubmissionQuestion(
      questionId: questionId,
      orderIndex: orderIndex,
      questionType: questionType,
      points: points,
      questionText: questionText,
      attachmentPath: attachmentPath,
      correctOptionIndex: correctOptionIndex,
      correctAnswer: correctAnswer,
      options: options,
      studentAnswer: studentAnswer != null
          ? studentAnswer.value
          : this.studentAnswer,
      score: score != null ? score.value : this.score,
    );
  }

  @override
  List<Object?> get props => [
    questionId,
    orderIndex,
    questionType,
    points,
    questionText,
    attachmentPath,
    correctOptionIndex,
    correctAnswer,
    options,
    studentAnswer,
    score,
  ];
}

/// Strictly RAM-only submission detail (`GET .../submissions/{submissionId}`).
class QuizSubmissionDetail extends Equatable {
  final String submissionId;
  final String studentFullName;
  final String? studentIdInCourse;
  final DateTime submissionDateTime;
  final double? totalScore;
  final double quizTotalPoints;
  final GradingStatus gradingStatus;
  final List<QuizSubmissionQuestion> questions;

  const QuizSubmissionDetail({
    required this.submissionId,
    required this.studentFullName,
    this.studentIdInCourse,
    required this.submissionDateTime,
    this.totalScore,
    required this.quizTotalPoints,
    required this.gradingStatus,
    this.questions = const <QuizSubmissionQuestion>[],
  });

  bool get isGraded => gradingStatus == GradingStatus.graded;

  QuizSubmissionDetail copyWith({
    FieldUpdate<double?>? totalScore,
    double? quizTotalPoints,
    GradingStatus? gradingStatus,
    List<QuizSubmissionQuestion>? questions,
  }) {
    return QuizSubmissionDetail(
      submissionId: submissionId,
      studentFullName: studentFullName,
      studentIdInCourse: studentIdInCourse,
      submissionDateTime: submissionDateTime,
      totalScore: totalScore != null ? totalScore.value : this.totalScore,
      quizTotalPoints: quizTotalPoints ?? this.quizTotalPoints,
      gradingStatus: gradingStatus ?? this.gradingStatus,
      questions: questions ?? this.questions,
    );
  }

  @override
  List<Object?> get props => [
    submissionId,
    studentFullName,
    studentIdInCourse,
    submissionDateTime,
    totalScore,
    quizTotalPoints,
    gradingStatus,
    questions,
  ];
}

/// Strictly Tier-1 RAM-only proctoring report (`GET .../submissions/{id}/report`).
class CheatingDetectionReport extends Equatable {
  final String submissionId;
  final String studentFullName;
  final String? studentIdInCourse;
  final double riskScore;
  final String suspiciousBehavior;
  final String detectedObjects;
  final String reportJson;

  const CheatingDetectionReport({
    required this.submissionId,
    required this.studentFullName,
    this.studentIdInCourse,
    required this.riskScore,
    required this.suspiciousBehavior,
    required this.detectedObjects,
    required this.reportJson,
  });

  @override
  List<Object?> get props => [
    submissionId,
    studentFullName,
    studentIdInCourse,
    riskScore,
    suspiciousBehavior,
    detectedObjects,
    reportJson,
  ];
}

/// Strictly Tier-1 RAM-only metadata for a captured proctoring frame.
class ViolationCaptureItem extends Equatable {
  final String fileName;
  final String violationType;
  final int fileSizeBytes;
  final String downloadUrl;

  const ViolationCaptureItem({
    required this.fileName,
    required this.violationType,
    required this.fileSizeBytes,
    required this.downloadUrl,
  });

  @override
  List<Object?> get props => [
    fileName,
    violationType,
    fileSizeBytes,
    downloadUrl,
  ];
}
