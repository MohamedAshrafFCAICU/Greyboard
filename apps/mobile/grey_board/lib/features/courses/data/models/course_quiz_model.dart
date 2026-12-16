import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_quiz.dart';

/// Encrypted Hive CE (`quizzes_box`) & JSON model for safe [CourseQuiz] metadata.
///
/// Strictly omits questions, options, correct answers, and proctoring payloads.
class CourseQuizModel extends CourseQuiz {
  static const int currentSchemaVersion = 1;

  const CourseQuizModel({
    required super.id,
    required super.courseId,
    required super.title,
    super.description,
    required super.startDateTime,
    required super.durationMinutes,
    required super.totalPoints,
    required super.numberOfQuestions,
    required super.quizType,
    required super.enableAutoGradingForWrittenQuestions,
    required super.enableCheatDetection,
    super.isPublished = false,
    required super.status,
    super.displayStatus,
    super.submissionStatus,
    required super.createdOn,
  });

  factory CourseQuizModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
    bool isArabic = false,
  }) {
    final rawCourseId = (json['courseId'] ?? json['CourseId'] ?? '')
        .toString()
        .trim();
    final resolvedDesc = LocalizedFieldResolver.resolve(
      json,
      'description',
      isArabic: isArabic,
    );
    final rawQuestions = json['questions'] ?? json['Questions'];
    final questionCount =
        json['numberOfQuestions'] ?? json['NumberOfQuestions'];

    return CourseQuizModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      courseId: rawCourseId.isNotEmpty ? rawCourseId : fallbackCourseId.trim(),
      title: LocalizedFieldResolver.resolve(json, 'title', isArabic: isArabic),
      description: resolvedDesc.isEmpty ? null : resolvedDesc,
      startDateTime:
          CalendarGridHelper.parseUtcTimestamp(
            json['startDateTime'] ?? json['StartDateTime'],
          ) ??
          DateTime.now().toUtc(),
      durationMinutes: _parseInt(
        json['durationMinutes'] ?? json['DurationMinutes'],
      ),
      totalPoints: _parseDouble(json['totalPoints'] ?? json['TotalPoints']),
      numberOfQuestions: questionCount != null
          ? _parseInt(questionCount)
          : (rawQuestions is List ? rawQuestions.length : 0),
      quizType: QuizType.fromWire(json['quizType'] ?? json['QuizType']),
      enableAutoGradingForWrittenQuestions: _parseBool(
        json['enableAutoGradingForWrittenQuestions'] ??
            json['EnableAutoGradingForWrittenQuestions'],
      ),
      enableCheatDetection: _parseBool(
        json['enableCheatDetection'] ?? json['EnableCheatDetection'],
      ),
      isPublished: _parseBool(json['isPublished'] ?? json['IsPublished']),
      status: QuizStatus.fromString(
        (json['status'] ?? json['Status'])?.toString(),
      ),
      displayStatus: QuizDisplayStatus.fromString(
        (json['displayStatus'] ?? json['DisplayStatus'])?.toString(),
      ),
      submissionStatus: QuizSubmissionStatus.fromString(
        (json['submissionStatus'] ?? json['SubmissionStatus'])?.toString(),
      ),
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(
            json['createdOn'] ?? json['CreatedOn'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  static CourseQuizModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    if (id.isEmpty) return null;
    return CourseQuizModel(
      id: id,
      courseId: (json['courseId'] ?? '').toString().trim(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] as String?)?.trim().isEmpty == true
          ? null
          : json['description'] as String?,
      startDateTime:
          CalendarGridHelper.parseUtcTimestamp(json['startDateTime']) ??
          DateTime.now().toUtc(),
      durationMinutes: _parseInt(json['durationMinutes']),
      totalPoints: _parseDouble(json['totalPoints']),
      numberOfQuestions: _parseInt(json['numberOfQuestions']),
      quizType: QuizType.fromWire(json['quizType']),
      enableAutoGradingForWrittenQuestions: _parseBool(
        json['enableAutoGradingForWrittenQuestions'],
      ),
      enableCheatDetection: _parseBool(json['enableCheatDetection']),
      isPublished: _parseBool(json['isPublished']),
      status: QuizStatus.fromString(json['status']?.toString()),
      displayStatus: QuizDisplayStatus.fromString(
        json['displayStatus']?.toString(),
      ),
      submissionStatus: QuizSubmissionStatus.fromString(
        json['submissionStatus']?.toString(),
      ),
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(json['createdOn']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory CourseQuizModel.fromEntity(CourseQuiz entity) => CourseQuizModel(
    id: entity.id,
    courseId: entity.courseId,
    title: entity.title,
    description: entity.description,
    startDateTime: entity.startDateTime,
    durationMinutes: entity.durationMinutes,
    totalPoints: entity.totalPoints,
    numberOfQuestions: entity.numberOfQuestions,
    quizType: entity.quizType,
    enableAutoGradingForWrittenQuestions:
        entity.enableAutoGradingForWrittenQuestions,
    enableCheatDetection: entity.enableCheatDetection,
    isPublished: entity.isPublished,
    status: entity.status,
    displayStatus: entity.displayStatus,
    submissionStatus: entity.submissionStatus,
    createdOn: entity.createdOn,
  );

  /// Serializes strictly safe list metadata into `quizzes_box`.
  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'courseId': courseId,
    'title': title,
    if (description != null) 'description': description,
    'startDateTime': startDateTime.toUtc().toIso8601String(),
    'durationMinutes': durationMinutes,
    'totalPoints': totalPoints,
    'numberOfQuestions': numberOfQuestions,
    'quizType': quizType.wireValue,
    'enableAutoGradingForWrittenQuestions':
        enableAutoGradingForWrittenQuestions,
    'enableCheatDetection': enableCheatDetection,
    'isPublished': isPublished,
    'status': status.name,
    if (displayStatus != null) 'displayStatus': displayStatus!.name,
    if (submissionStatus != null) 'submissionStatus': submissionStatus!.name,
    'createdOn': createdOn.toUtc().toIso8601String(),
  };

  CourseQuizModel copyWithModel({
    bool? isPublished,
    FieldUpdate<String?>? description,
    QuizStatus? status,
    FieldUpdate<QuizDisplayStatus?>? displayStatus,
    FieldUpdate<QuizSubmissionStatus?>? submissionStatus,
  }) => CourseQuizModel(
    id: id,
    courseId: courseId,
    title: title,
    description: description != null ? description.value : this.description,
    startDateTime: startDateTime,
    durationMinutes: durationMinutes,
    totalPoints: totalPoints,
    numberOfQuestions: numberOfQuestions,
    quizType: quizType,
    enableAutoGradingForWrittenQuestions: enableAutoGradingForWrittenQuestions,
    enableCheatDetection: enableCheatDetection,
    isPublished: isPublished ?? this.isPublished,
    status: status ?? this.status,
    displayStatus: displayStatus != null
        ? displayStatus.value
        : this.displayStatus,
    submissionStatus: submissionStatus != null
        ? submissionStatus.value
        : this.submissionStatus,
    createdOn: createdOn,
  );

  CourseQuiz toEntity() => CourseQuiz(
    id: id,
    courseId: courseId,
    title: title,
    description: description,
    startDateTime: startDateTime,
    durationMinutes: durationMinutes,
    totalPoints: totalPoints,
    numberOfQuestions: numberOfQuestions,
    quizType: quizType,
    enableAutoGradingForWrittenQuestions: enableAutoGradingForWrittenQuestions,
    enableCheatDetection: enableCheatDetection,
    isPublished: isPublished,
    status: status,
    displayStatus: displayStatus,
    submissionStatus: submissionStatus,
    createdOn: createdOn,
  );
}

/// Strictly Tier-1 RAM-only JSON parser for [QuizOption].
class QuizOptionModel extends QuizOption {
  const QuizOptionModel({
    required super.id,
    required super.orderIndex,
    required super.optionText,
    super.isCorrect = false,
  });

  factory QuizOptionModel.fromJson(Map<String, dynamic> json) =>
      QuizOptionModel(
        id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
        orderIndex: _parseInt(json['orderIndex'] ?? json['OrderIndex']),
        optionText: (json['optionText'] ?? json['OptionText'] ?? '').toString(),
        isCorrect: _parseBool(json['isCorrect'] ?? json['IsCorrect']),
      );
}

/// Strictly Tier-1 RAM-only JSON parser for [QuizQuestion].
class QuizQuestionModel extends QuizQuestion {
  const QuizQuestionModel({
    required super.id,
    required super.orderIndex,
    required super.questionType,
    required super.points,
    required super.questionText,
    super.attachmentPath,
    super.correctOptionIndex,
    super.correctAnswer,
    super.options = const <QuizOption>[],
  });

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] ?? json['Options'];
    final options = rawOptions is List
        ? rawOptions
              .whereType<Map>()
              .map(
                (e) => QuizOptionModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList(growable: false)
        : const <QuizOptionModel>[];
    final sortedOptions = List<QuizOption>.of(options)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final rawAttachment = (json['attachmentPath'] ?? json['AttachmentPath'])
        ?.toString()
        .trim();
    final rawCorrectAnswer = (json['correctAnswer'] ?? json['CorrectAnswer'])
        ?.toString()
        .trim();

    return QuizQuestionModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      orderIndex: _parseInt(json['orderIndex'] ?? json['OrderIndex']),
      questionType: QuizQuestionType.fromWire(
        json['questionType'] ?? json['QuestionType'],
      ),
      points: _parseDouble(json['points'] ?? json['Points']),
      questionText: (json['questionText'] ?? json['QuestionText'] ?? '')
          .toString(),
      attachmentPath: rawAttachment == null || rawAttachment.isEmpty
          ? null
          : rawAttachment,
      correctOptionIndex: _parseNullableInt(
        json['correctOptionIndex'] ?? json['CorrectOptionIndex'],
      ),
      correctAnswer: rawCorrectAnswer == null || rawCorrectAnswer.isEmpty
          ? null
          : rawCorrectAnswer,
      options: List<QuizOption>.unmodifiable(sortedOptions),
    );
  }
}

/// Strictly Tier-1 RAM-only JSON parser for [QuizDetail].
class QuizDetailModel extends QuizDetail {
  const QuizDetailModel({
    required super.summary,
    required super.randomizeQuestions,
    required super.showCorrectAnswers,
    super.questions = const <QuizQuestion>[],
  });

  factory QuizDetailModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
    bool isArabic = false,
  }) {
    final summaryModel = CourseQuizModel.fromJson(
      json,
      fallbackCourseId: fallbackCourseId,
      isArabic: isArabic,
    );
    final rawQuestions = json['questions'] ?? json['Questions'];
    final questions = rawQuestions is List
        ? rawQuestions
              .whereType<Map>()
              .map(
                (e) => QuizQuestionModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : <QuizQuestionModel>[];
    questions.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return QuizDetailModel(
      summary: summaryModel.toEntity(),
      randomizeQuestions: _parseBool(
        json['randomizeQuestions'] ?? json['RandomizeQuestions'],
      ),
      showCorrectAnswers: _parseBool(
        json['showCorrectAnswers'] ?? json['ShowCorrectAnswers'],
      ),
      questions: List<QuizQuestion>.unmodifiable(questions),
    );
  }

  QuizDetail toEntity() => QuizDetail(
    summary: summary,
    randomizeQuestions: randomizeQuestions,
    showCorrectAnswers: showCorrectAnswers,
    questions: questions,
  );
}

int _parseInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
}

int? _parseNullableInt(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString().trim());
}

double _parseDouble(dynamic raw) {
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw?.toString().trim() ?? '') ?? 0.0;
}

bool _parseBool(dynamic raw) {
  if (raw is bool) return raw;
  final s = raw?.toString().trim().toLowerCase() ?? '';
  return s == 'true' || s == '1';
}
