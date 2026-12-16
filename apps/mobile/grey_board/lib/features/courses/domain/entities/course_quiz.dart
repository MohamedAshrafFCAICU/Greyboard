import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';

/// Backend `QuizType` enum (`0 = MCQOnly`, `1 = WrittenOnly`, `2 = Both`).
enum QuizType {
  mcqOnly(0),
  writtenOnly(1),
  both(2);

  final int wireValue;

  const QuizType(this.wireValue);

  static QuizType fromWire(dynamic raw) {
    if (raw is int) {
      return QuizType.values.firstWhere(
        (v) => v.wireValue == raw,
        orElse: () => QuizType.mcqOnly,
      );
    }
    final s = raw?.toString().trim().toLowerCase() ?? '';
    return switch (s) {
      '1' || 'writtenonly' || 'written_only' => QuizType.writtenOnly,
      '2' || 'both' => QuizType.both,
      _ => QuizType.mcqOnly,
    };
  }
}

/// Backend `QuestionType` enum (`0 = MCQ`, `1 = Written`).
enum QuizQuestionType {
  mcq(0),
  written(1);

  final int wireValue;

  const QuizQuestionType(this.wireValue);

  static QuizQuestionType fromWire(dynamic raw) {
    if (raw is int) {
      return raw == 1 ? QuizQuestionType.written : QuizQuestionType.mcq;
    }
    final s = raw?.toString().trim().toLowerCase() ?? '';
    return (s == '1' || s == 'written')
        ? QuizQuestionType.written
        : QuizQuestionType.mcq;
  }
}

/// Lifecycle status of a quiz (`QuizStatus` enum on backend).
enum QuizStatus {
  pending,
  launched,
  ended;

  static QuizStatus fromString(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'launched' => QuizStatus.launched,
      'ended' => QuizStatus.ended,
      _ => QuizStatus.pending,
    };
  }
}

/// Student-facing computed display state on backend (`Upcoming`, `Active`,
/// `Completed`, `Ended`).
enum QuizDisplayStatus {
  upcoming,
  active,
  completed,
  ended;

  static QuizDisplayStatus? fromString(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'upcoming' => QuizDisplayStatus.upcoming,
      'active' => QuizDisplayStatus.active,
      'completed' => QuizDisplayStatus.completed,
      'ended' => QuizDisplayStatus.ended,
      _ => null,
    };
  }
}

/// Student submission status (`Pending` or `Submitted`).
enum QuizSubmissionStatus {
  pending,
  submitted;

  static QuizSubmissionStatus? fromString(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'submitted' => QuizSubmissionStatus.submitted,
      'pending' => QuizSubmissionStatus.pending,
      _ => null,
    };
  }
}

/// Safe metadata-only quiz entity eligible for encrypted Hive storage (`quizzes_box`).
///
/// Never stores questions, options, correct answers, or proctoring evidence.
class CourseQuiz extends Equatable {
  final String id;
  final String courseId;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final int durationMinutes;
  final double totalPoints;
  final int numberOfQuestions;
  final QuizType quizType;
  final bool enableAutoGradingForWrittenQuestions;
  final bool enableCheatDetection;
  final bool isPublished;
  final QuizStatus status;
  final QuizDisplayStatus? displayStatus;
  final QuizSubmissionStatus? submissionStatus;
  final DateTime createdOn;

  const CourseQuiz({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.durationMinutes,
    required this.totalPoints,
    required this.numberOfQuestions,
    required this.quizType,
    required this.enableAutoGradingForWrittenQuestions,
    required this.enableCheatDetection,
    this.isPublished = false,
    required this.status,
    this.displayStatus,
    this.submissionStatus,
    required this.createdOn,
  });

  static const int graceMinutes = 1;

  DateTime get endDateTime =>
      startDateTime.add(Duration(minutes: durationMinutes));

  DateTime get deadlineWithGrace =>
      endDateTime.add(const Duration(minutes: graceMinutes));

  bool isEndedAt(DateTime nowUtc) =>
      status == QuizStatus.ended || !nowUtc.isBefore(endDateTime);

  bool isEndedPastGraceAt(DateTime nowUtc) =>
      status == QuizStatus.ended || !nowUtc.isBefore(deadlineWithGrace);

  bool get isSubmittedByStudent =>
      submissionStatus == QuizSubmissionStatus.submitted ||
      displayStatus == QuizDisplayStatus.completed;

  QuizDisplayStatus effectiveDisplayStatusAt(DateTime nowUtc) {
    if (displayStatus != null) return displayStatus!;
    if (isSubmittedByStudent) return QuizDisplayStatus.completed;
    if (isEndedAt(nowUtc)) return QuizDisplayStatus.ended;
    if (status == QuizStatus.launched || !nowUtc.isBefore(startDateTime)) {
      return QuizDisplayStatus.active;
    }
    return QuizDisplayStatus.upcoming;
  }

  CourseQuiz copyWith({
    String? id,
    String? courseId,
    String? title,
    FieldUpdate<String?>? description,
    DateTime? startDateTime,
    int? durationMinutes,
    double? totalPoints,
    int? numberOfQuestions,
    QuizType? quizType,
    bool? enableAutoGradingForWrittenQuestions,
    bool? enableCheatDetection,
    bool? isPublished,
    QuizStatus? status,
    FieldUpdate<QuizDisplayStatus?>? displayStatus,
    FieldUpdate<QuizSubmissionStatus?>? submissionStatus,
    DateTime? createdOn,
  }) {
    return CourseQuiz(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: description != null ? description.value : this.description,
      startDateTime: startDateTime ?? this.startDateTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      totalPoints: totalPoints ?? this.totalPoints,
      numberOfQuestions: numberOfQuestions ?? this.numberOfQuestions,
      quizType: quizType ?? this.quizType,
      enableAutoGradingForWrittenQuestions:
          enableAutoGradingForWrittenQuestions ??
          this.enableAutoGradingForWrittenQuestions,
      enableCheatDetection: enableCheatDetection ?? this.enableCheatDetection,
      isPublished: isPublished ?? this.isPublished,
      status: status ?? this.status,
      displayStatus: displayStatus != null
          ? displayStatus.value
          : this.displayStatus,
      submissionStatus: submissionStatus != null
          ? submissionStatus.value
          : this.submissionStatus,
      createdOn: createdOn ?? this.createdOn,
    );
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    title,
    description,
    startDateTime,
    durationMinutes,
    totalPoints,
    numberOfQuestions,
    quizType,
    enableAutoGradingForWrittenQuestions,
    enableCheatDetection,
    isPublished,
    status,
    displayStatus,
    submissionStatus,
    createdOn,
  ];
}

/// Strictly Tier-1 RAM-only MCQ option.
class QuizOption extends Equatable {
  final String id;
  final int orderIndex;
  final String optionText;
  final bool isCorrect;

  const QuizOption({
    required this.id,
    required this.orderIndex,
    required this.optionText,
    this.isCorrect = false,
  });

  @override
  List<Object?> get props => [id, orderIndex, optionText, isCorrect];
}

/// Strictly Tier-1 RAM-only quiz question (`GET /api/courses/{cId}/quizzes/{qId}`).
class QuizQuestion extends Equatable {
  final String id;
  final int orderIndex;
  final QuizQuestionType questionType;
  final double points;
  final String questionText;
  final String? attachmentPath;
  final int? correctOptionIndex;
  final String? correctAnswer;
  final List<QuizOption> options;

  const QuizQuestion({
    required this.id,
    required this.orderIndex,
    required this.questionType,
    required this.points,
    required this.questionText,
    this.attachmentPath,
    this.correctOptionIndex,
    this.correctAnswer,
    this.options = const <QuizOption>[],
  });

  @override
  List<Object?> get props => [
    id,
    orderIndex,
    questionType,
    points,
    questionText,
    attachmentPath,
    correctOptionIndex,
    correctAnswer,
    options,
  ];
}

/// Strictly Tier-1 RAM-only detailed quiz payload including questions & options.
class QuizDetail extends Equatable {
  final CourseQuiz summary;
  final bool randomizeQuestions;
  final bool showCorrectAnswers;
  final List<QuizQuestion> questions;

  const QuizDetail({
    required this.summary,
    required this.randomizeQuestions,
    required this.showCorrectAnswers,
    this.questions = const <QuizQuestion>[],
  });

  String get id => summary.id;
  String get courseId => summary.courseId;

  @override
  List<Object?> get props => [
    summary,
    randomizeQuestions,
    showCorrectAnswers,
    questions,
  ];
}
