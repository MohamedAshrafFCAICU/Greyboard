import '../../../../core/utils/calendar_grid_helper.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/quiz_submission.dart';

/// JSON parser for Part B3 `QuizSubmissionItemResponse` (RAM-only, never Hive).
class QuizSubmissionListItemModel extends QuizSubmissionListItem {
  const QuizSubmissionListItemModel({
    required super.submissionId,
    required super.studentFullName,
    super.studentIdInCourse,
    required super.submissionDateTime,
    required super.gradingStatus,
  });

  factory QuizSubmissionListItemModel.fromJson(Map<String, dynamic> json) {
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();
    return QuizSubmissionListItemModel(
      submissionId: (json['submissionId'] ?? json['SubmissionId'] ?? '')
          .toString()
          .trim(),
      studentFullName:
          (json['studentFullName'] ?? json['StudentFullName'] ?? '')
              .toString()
              .trim(),
      studentIdInCourse: rawStudentId == null || rawStudentId.isEmpty
          ? null
          : rawStudentId,
      submissionDateTime:
          CalendarGridHelper.parseUtcTimestamp(
            json['submissionDateTime'] ?? json['SubmissionDateTime'],
          ) ??
          DateTime.now().toUtc(),
      gradingStatus:
          GradingStatus.fromNullableString(
            (json['gradingStatus'] ?? json['GradingStatus'])?.toString(),
          ) ??
          GradingStatus.pending,
    );
  }

  QuizSubmissionListItem toEntity() => QuizSubmissionListItem(
    submissionId: submissionId,
    studentFullName: studentFullName,
    studentIdInCourse: studentIdInCourse,
    submissionDateTime: submissionDateTime,
    gradingStatus: gradingStatus,
  );
}

class QuizSubmissionOptionModel extends QuizSubmissionOption {
  const QuizSubmissionOptionModel({
    required super.optionId,
    required super.orderIndex,
    required super.optionText,
    required super.isCorrect,
  });

  factory QuizSubmissionOptionModel.fromJson(Map<String, dynamic> json) =>
      QuizSubmissionOptionModel(
        optionId: (json['optionId'] ?? json['OptionId'] ?? '')
            .toString()
            .trim(),
        orderIndex: _asInt(json['orderIndex'] ?? json['OrderIndex']),
        optionText: (json['optionText'] ?? json['OptionText'] ?? '').toString(),
        isCorrect: _asBool(json['isCorrect'] ?? json['IsCorrect']),
      );

  QuizSubmissionOption toEntity() => QuizSubmissionOption(
    optionId: optionId,
    orderIndex: orderIndex,
    optionText: optionText,
    isCorrect: isCorrect,
  );
}

class QuizSubmissionAnswerModel extends QuizSubmissionAnswer {
  const QuizSubmissionAnswerModel({
    required super.answerId,
    super.chosenOptionIndex,
    super.textAnswer,
    super.isCorrect,
    super.score,
  });

  factory QuizSubmissionAnswerModel.fromJson(Map<String, dynamic> json) {
    final rawText = (json['textAnswer'] ?? json['TextAnswer'])
        ?.toString()
        .trim();
    return QuizSubmissionAnswerModel(
      answerId: (json['answerId'] ?? json['AnswerId'] ?? '').toString().trim(),
      chosenOptionIndex: _asNullableInt(
        json['chosenOptionIndex'] ?? json['ChosenOptionIndex'],
      ),
      textAnswer: rawText == null || rawText.isEmpty ? null : rawText,
      isCorrect: _asNullableBool(json['isCorrect'] ?? json['IsCorrect']),
      score: _asNullableDouble(json['score'] ?? json['Score']),
    );
  }

  QuizSubmissionAnswer toEntity() => QuizSubmissionAnswer(
    answerId: answerId,
    chosenOptionIndex: chosenOptionIndex,
    textAnswer: textAnswer,
    isCorrect: isCorrect,
    score: score,
  );
}

class QuizSubmissionQuestionModel extends QuizSubmissionQuestion {
  const QuizSubmissionQuestionModel({
    required super.questionId,
    required super.orderIndex,
    required super.questionType,
    required super.points,
    required super.questionText,
    super.attachmentPath,
    super.correctOptionIndex,
    super.correctAnswer,
    super.options = const <QuizSubmissionOption>[],
    super.studentAnswer,
    super.score,
  });

  factory QuizSubmissionQuestionModel.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] ?? json['Options'];
    final options = rawOptions is List
        ? rawOptions
              .whereType<Map>()
              .map(
                (e) => QuizSubmissionOptionModel.fromJson(
                  Map<String, dynamic>.from(e),
                ).toEntity(),
              )
              .toList()
        : <QuizSubmissionOption>[];
    options.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final rawAnswer = json['studentAnswer'] ?? json['StudentAnswer'];
    final studentAnswer = rawAnswer is Map
        ? QuizSubmissionAnswerModel.fromJson(
            Map<String, dynamic>.from(rawAnswer),
          ).toEntity()
        : null;

    final rawAttachment = (json['attachmentPath'] ?? json['AttachmentPath'])
        ?.toString()
        .trim();
    final rawCorrectAnswer = (json['correctAnswer'] ?? json['CorrectAnswer'])
        ?.toString()
        .trim();

    return QuizSubmissionQuestionModel(
      questionId: (json['questionId'] ?? json['QuestionId'] ?? '')
          .toString()
          .trim(),
      orderIndex: _asInt(json['orderIndex'] ?? json['OrderIndex']),
      questionType: QuizQuestionType.fromWire(
        json['questionType'] ?? json['QuestionType'],
      ),
      points: _asDouble(json['points'] ?? json['Points']),
      questionText: (json['questionText'] ?? json['QuestionText'] ?? '')
          .toString(),
      attachmentPath: rawAttachment == null || rawAttachment.isEmpty
          ? null
          : rawAttachment,
      correctOptionIndex: _asNullableInt(
        json['correctOptionIndex'] ?? json['CorrectOptionIndex'],
      ),
      correctAnswer: rawCorrectAnswer == null || rawCorrectAnswer.isEmpty
          ? null
          : rawCorrectAnswer,
      options: List<QuizSubmissionOption>.unmodifiable(options),
      studentAnswer: studentAnswer,
      score:
          _asNullableDouble(json['score'] ?? json['Score']) ??
          studentAnswer?.score,
    );
  }

  QuizSubmissionQuestion toEntity() => QuizSubmissionQuestion(
    questionId: questionId,
    orderIndex: orderIndex,
    questionType: questionType,
    points: points,
    questionText: questionText,
    attachmentPath: attachmentPath,
    correctOptionIndex: correctOptionIndex,
    correctAnswer: correctAnswer,
    options: options,
    studentAnswer: studentAnswer,
    score: score,
  );
}

class QuizSubmissionDetailModel extends QuizSubmissionDetail {
  const QuizSubmissionDetailModel({
    required super.submissionId,
    required super.studentFullName,
    super.studentIdInCourse,
    required super.submissionDateTime,
    super.totalScore,
    required super.quizTotalPoints,
    required super.gradingStatus,
    super.questions = const <QuizSubmissionQuestion>[],
  });

  factory QuizSubmissionDetailModel.fromJson(Map<String, dynamic> json) {
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();
    final rawQuestions = json['questions'] ?? json['Questions'];
    final questions = rawQuestions is List
        ? rawQuestions
              .whereType<Map>()
              .map(
                (e) => QuizSubmissionQuestionModel.fromJson(
                  Map<String, dynamic>.from(e),
                ).toEntity(),
              )
              .toList()
        : <QuizSubmissionQuestion>[];
    questions.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return QuizSubmissionDetailModel(
      submissionId: (json['submissionId'] ?? json['SubmissionId'] ?? '')
          .toString()
          .trim(),
      studentFullName:
          (json['studentFullName'] ?? json['StudentFullName'] ?? '')
              .toString()
              .trim(),
      studentIdInCourse: rawStudentId == null || rawStudentId.isEmpty
          ? null
          : rawStudentId,
      submissionDateTime:
          CalendarGridHelper.parseUtcTimestamp(
            json['submissionDateTime'] ?? json['SubmissionDateTime'],
          ) ??
          DateTime.now().toUtc(),
      totalScore: _asNullableDouble(json['totalScore'] ?? json['TotalScore']),
      quizTotalPoints: _asDouble(
        json['quizTotalPoints'] ?? json['QuizTotalPoints'],
      ),
      gradingStatus:
          GradingStatus.fromNullableString(
            (json['gradingStatus'] ?? json['GradingStatus'])?.toString(),
          ) ??
          GradingStatus.pending,
      questions: List<QuizSubmissionQuestion>.unmodifiable(questions),
    );
  }

  QuizSubmissionDetail toEntity() => QuizSubmissionDetail(
    submissionId: submissionId,
    studentFullName: studentFullName,
    studentIdInCourse: studentIdInCourse,
    submissionDateTime: submissionDateTime,
    totalScore: totalScore,
    quizTotalPoints: quizTotalPoints,
    gradingStatus: gradingStatus,
    questions: questions,
  );
}

class CheatingDetectionReportModel extends CheatingDetectionReport {
  const CheatingDetectionReportModel({
    required super.submissionId,
    required super.studentFullName,
    super.studentIdInCourse,
    required super.riskScore,
    required super.suspiciousBehavior,
    required super.detectedObjects,
    required super.reportJson,
  });

  factory CheatingDetectionReportModel.fromJson(Map<String, dynamic> json) {
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();
    return CheatingDetectionReportModel(
      submissionId: (json['submissionId'] ?? json['SubmissionId'] ?? '')
          .toString()
          .trim(),
      studentFullName:
          (json['studentFullName'] ?? json['StudentFullName'] ?? '')
              .toString()
              .trim(),
      studentIdInCourse: rawStudentId == null || rawStudentId.isEmpty
          ? null
          : rawStudentId,
      riskScore: _asDouble(json['riskScore'] ?? json['RiskScore']),
      suspiciousBehavior:
          (json['suspiciousBehavior'] ?? json['SuspiciousBehavior'] ?? '')
              .toString(),
      detectedObjects:
          (json['detectedObjects'] ?? json['DetectedObjects'] ?? '').toString(),
      reportJson: (json['reportJson'] ?? json['ReportJson'] ?? '').toString(),
    );
  }

  CheatingDetectionReport toEntity() => CheatingDetectionReport(
    submissionId: submissionId,
    studentFullName: studentFullName,
    studentIdInCourse: studentIdInCourse,
    riskScore: riskScore,
    suspiciousBehavior: suspiciousBehavior,
    detectedObjects: detectedObjects,
    reportJson: reportJson,
  );
}

class ViolationCaptureItemModel extends ViolationCaptureItem {
  const ViolationCaptureItemModel({
    required super.fileName,
    required super.violationType,
    required super.fileSizeBytes,
    required super.downloadUrl,
  });

  factory ViolationCaptureItemModel.fromJson(Map<String, dynamic> json) =>
      ViolationCaptureItemModel(
        fileName: (json['fileName'] ?? json['FileName'] ?? '')
            .toString()
            .trim(),
        violationType: (json['violationType'] ?? json['ViolationType'] ?? '')
            .toString()
            .trim(),
        fileSizeBytes: _asInt(json['fileSizeBytes'] ?? json['FileSizeBytes']),
        downloadUrl: (json['downloadUrl'] ?? json['DownloadUrl'] ?? '')
            .toString()
            .trim(),
      );

  ViolationCaptureItem toEntity() => ViolationCaptureItem(
    fileName: fileName,
    violationType: violationType,
    fileSizeBytes: fileSizeBytes,
    downloadUrl: downloadUrl,
  );
}

int _asInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
}

int? _asNullableInt(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString().trim());
}

double _asDouble(dynamic raw) {
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw?.toString().trim() ?? '') ?? 0.0;
}

double? _asNullableDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString().trim());
}

bool _asBool(dynamic raw) {
  if (raw is bool) return raw;
  final s = raw?.toString().trim().toLowerCase() ?? '';
  return s == 'true' || s == '1';
}

bool? _asNullableBool(dynamic raw) {
  if (raw == null) return null;
  if (raw is bool) return raw;
  final s = raw.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') return true;
  if (s == 'false' || s == '0') return false;
  return null;
}
