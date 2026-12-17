import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';

/// Shared multipart form builder, envelope parser, and error normalizer for
/// [CourseQuizzesRemoteDataSourceImpl].
class QuizRemoteMapper {
  static const String cheatDetectionChangeNotAllowedErrorCode =
      'CHEAT_DETECTION_CHANGE_NOT_ALLOWED';
  static const String quizNotActiveErrorCode = 'QUIZ_NOT_ACTIVE';
  static const String quizDeletedErrorCode = 'QUIZ_DELETED';
  static const String instructorOnlyErrorCode = 'INSTRUCTOR_ONLY';
  static const String quizEndedErrorCode = 'QUIZ_ENDED';
  static const String quizNotLaunchedErrorCode = 'QUIZ_NOT_LAUNCHED';
  static const String alreadySubmittedErrorCode = 'ALREADY_SUBMITTED';
  static const String quizNotAvailableErrorCode = 'QUIZ_NOT_AVAILABLE';
  static const String scoreExceedsPointsErrorCode = 'SCORE_EXCEEDS_POINTS';
  static const String scoreExceedsTotalPointsErrorCode =
      'SCORE_EXCEEDS_TOTAL_POINTS';
  static const String alreadyPublishedErrorCode = 'ALREADY_PUBLISHED';
  static const String cheatingReportNotReadyErrorCode =
      'CHEATING_REPORT_NOT_READY';
  static const String gradeItemMissingErrorCode = 'GRADE_ITEM_NOT_FOUND';
  static const String quizHasSubmissionsErrorCode = 'QUIZ_HAS_SUBMISSIONS';
  static const String quizAlreadyPublishedErrorCode = 'QUIZ_ALREADY_PUBLISHED';

  const QuizRemoteMapper._();

  static Future<FormData> buildQuizFormData({
    String? quizId,
    required String title,
    String? description,
    required DateTime startDateTimeUtc,
    required int durationMinutes,
    required double totalPoints,
    required QuizType quizType,
    required bool randomizeQuestions,
    required bool showCorrectAnswers,
    required bool enableAutoGradingForWrittenQuestions,
    required bool enableCheatDetection,
    required List<QuizQuestionInput> questions,
    bool includeEmptyDescription = false,
  }) async {
    final formData = FormData();
    void addField(String key, String value) =>
        formData.fields.add(MapEntry(key, value));

    if (quizId != null && quizId.trim().isNotEmpty) {
      addField('QuizId', quizId.trim());
    }
    addField('Title', title.trim());
    final trimmedDesc = description?.trim() ?? '';
    if (trimmedDesc.isNotEmpty) {
      addField('Description', trimmedDesc);
    } else if (includeEmptyDescription) {
      addField('Description', '');
    }
    addField('StartDateTime', startDateTimeUtc.toUtc().toIso8601String());
    addField('DurationMinutes', durationMinutes.toString());
    addField('TotalPoints', formatDecimalField(totalPoints));
    addField('QuizType', quizType.wireValue.toString());
    addField('RandomizeQuestions', randomizeQuestions.toString());
    addField('ShowCorrectAnswers', showCorrectAnswers.toString());
    addField(
      'EnableAutoGradingForWrittenQuestions',
      enableAutoGradingForWrittenQuestions.toString(),
    );
    addField('EnableCheatDetection', enableCheatDetection.toString());

    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      addField('Questions[$i].OrderIndex', q.orderIndex.toString());
      addField(
        'Questions[$i].QuestionType',
        q.questionType.wireValue.toString(),
      );
      addField('Questions[$i].Points', formatDecimalField(q.points));
      addField('Questions[$i].QuestionText', q.questionText.trim());

      final preservedPath = q.attachmentPath?.trim() ?? '';
      if (q.imageFile == null && preservedPath.isNotEmpty) {
        addField('Questions[$i].AttachmentPath', preservedPath);
      }

      if (q.questionType == QuizQuestionType.mcq) {
        if (q.correctOptionIndex != null) {
          addField(
            'Questions[$i].CorrectOptionIndex',
            q.correctOptionIndex.toString(),
          );
        }
        for (var j = 0; j < q.options.length; j++) {
          final opt = q.options[j];
          addField(
            'Questions[$i].Options[$j].OrderIndex',
            opt.orderIndex.toString(),
          );
          addField(
            'Questions[$i].Options[$j].OptionText',
            opt.optionText.trim(),
          );
          addField(
            'Questions[$i].Options[$j].IsCorrect',
            opt.isCorrect.toString(),
          );
        }
      } else {
        final answer = q.correctAnswer?.trim() ?? '';
        if (answer.isNotEmpty) {
          addField('Questions[$i].CorrectAnswer', answer);
        }
      }

      if (q.imageFile != null) {
        final multipartFile = await _buildQuestionImageFile(q.imageFile!);
        formData.files.add(MapEntry(q.orderIndex.toString(), multipartFile));
      }
    }

    return formData;
  }

  static Future<MultipartFile> _buildQuestionImageFile(
    AttachmentUploadInput input,
  ) async {
    final xFile = input.bytes != null && input.filePath.trim().isEmpty
        ? XFile.fromData(
            input.bytes!,
            name: input.fileName,
            mimeType: input.mimeType,
          )
        : XFile(input.filePath, name: input.fileName, mimeType: input.mimeType);

    final validation = await MediaFileValidator.validateImage(
      xFile,
      filePrefix: 'quiz_q',
      maxBytes: MediaLimits.maxQuizQuestionImageBytes,
    );
    if (!validation.isValid) {
      throw MediaValidationFailure(
        validation.errorCode ?? MediaValidationErrorCode.unreadable,
      );
    }

    final sizeBytes = validation.sizeBytes ?? input.sizeBytes;
    if (input.bytes != null && input.filePath.trim().isEmpty) {
      return MultipartFile.fromBytes(
        input.bytes!,
        filename: validation.safeFileName!,
        contentType: DioMediaType.parse(validation.detectedMime!),
      );
    }
    return MultipartFile.fromStream(
      () => xFile.openRead(),
      sizeBytes,
      filename: validation.safeFileName!,
      contentType: DioMediaType.parse(validation.detectedMime!),
    );
  }

  static Future<FormData> buildSubmitQuizFormData(SubmitQuizInput input) async {
    final formData = FormData();
    final answered = input.answers.where((a) => a.hasAnswer).toList();
    for (var i = 0; i < answered.length; i++) {
      final a = answered[i];
      formData.fields.add(
        MapEntry('request.Answers[$i].QuizQuestionId', a.questionId.trim()),
      );
      if (a.chosenOptionIndex != null) {
        formData.fields.add(
          MapEntry(
            'request.Answers[$i].ChosenOptionIndex',
            a.chosenOptionIndex.toString(),
          ),
        );
      }
      final trimmedText = a.textAnswer?.trim() ?? '';
      if (trimmedText.isNotEmpty) {
        formData.fields.add(
          MapEntry('request.Answers[$i].TextAnswer', trimmedText),
        );
      }
    }

    final rawPath = input.videoFilePath?.trim() ?? '';
    if (rawPath.isNotEmpty) {
      final xFile = XFile(
        rawPath,
        name: 'recording.mp4',
        mimeType: 'video/mp4',
      );
      final sizeBytes = await xFile.length();
      if (sizeBytes > MediaLimits.maxVideoBytes) {
        throw const MediaValidationFailure(
          MediaValidationErrorCode.fileTooLarge,
        );
      }
      if (sizeBytes > 0) {
        formData.files.add(
          MapEntry(
            'video',
            MultipartFile.fromStream(
              () => xFile.openRead(),
              sizeBytes,
              filename: 'recording.mp4',
              contentType: DioMediaType.parse('video/mp4'),
            ),
          ),
        );
      }
    }
    return formData;
  }

  static String formatDecimalField(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  static void ensureVoidEnvelopeSuccess(dynamic data, int? statusCode) {
    if (data is Map<String, dynamic>) {
      final envelope = ApiResponse<Object?>.fromJson(data, (raw) => raw);
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
    }
  }

  static ServerException toServerException(
    DioException e, {
    required bool isCourseLevelRead,
  }) {
    final parsed = DioErrorParser.parse(e);
    final status = parsed.statusCode;
    final codeUpper = parsed.code?.trim().toUpperCase() ?? '';
    final msgLower = parsed.message.toLowerCase();

    final restrictionCode = CourseForbiddenClassifier.classify(
      statusCode: status,
      errorCode: codeUpper,
      message: parsed.message,
    );
    if (restrictionCode != null) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: restrictionCode,
      );
    }

    final isCourseDeleted =
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted');

    final isCourseNotFound =
        status == 404 &&
        (isCourseLevelRead ||
            (msgLower.contains('course') &&
                !msgLower.contains('quiz') &&
                !msgLower.contains('submission') &&
                !msgLower.contains('question') &&
                !msgLower.contains('answer') &&
                !msgLower.contains('report') &&
                !msgLower.contains('capture') &&
                !msgLower.contains('grade')));

    final isCourseForbidden =
        status == 403 &&
        (isCourseLevelRead ||
            msgLower.contains('access this course') ||
            msgLower.contains('not enrolled') ||
            msgLower.contains('accepted member'));

    if (isCourseDeleted || isCourseNotFound || isCourseForbidden) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    final mappedCode = _mapKnownErrorCode(
      status,
      codeUpper,
      msgLower,
      parsed.code,
    );
    final normalizedFields = _normalizeFieldErrors(parsed.fieldErrors);
    return ServerException(
      parsed.message,
      statusCode: status,
      errorCode: mappedCode,
      validationErrors: normalizedFields.isEmpty ? null : normalizedFields,
    );
  }

  static String? _mapKnownErrorCode(
    int? status,
    String codeUpper,
    String msgLower,
    String? rawCode,
  ) {
    if (status == 403 &&
        (msgLower.contains('only instructors') ||
            msgLower.contains('creator or instructors'))) {
      return instructorOnlyErrorCode;
    }
    if (codeUpper == 'CHEATDETECTIONCHANGENOTALLOWED' ||
        codeUpper == cheatDetectionChangeNotAllowedErrorCode ||
        msgLower.contains('cheat detection')) {
      return cheatDetectionChangeNotAllowedErrorCode;
    }
    if (codeUpper == 'QUIZNOTACTIVE' ||
        codeUpper == quizNotActiveErrorCode ||
        msgLower.contains('quiz is not active')) {
      return quizNotActiveErrorCode;
    }
    if (codeUpper == 'QUIZDELETED' ||
        codeUpper == quizDeletedErrorCode ||
        msgLower.contains('quiz has been deleted')) {
      return quizDeletedErrorCode;
    }
    if (status == 403 && msgLower.contains('not available yet')) {
      return quizNotAvailableErrorCode;
    }
    if (codeUpper == 'QUIZENDED' ||
        codeUpper == quizEndedErrorCode ||
        msgLower.contains('because it has ended')) {
      return quizEndedErrorCode;
    }
    if (codeUpper == 'QUIZNOTLAUNCHED' ||
        codeUpper == quizNotLaunchedErrorCode ||
        msgLower.contains('cannot submit this quiz yet')) {
      return quizNotLaunchedErrorCode;
    }
    if (status == 404 &&
        (msgLower.contains('cheatingdetectionreport') ||
            msgLower.contains('cheating detection report') ||
            msgLower.contains('report was not found'))) {
      return cheatingReportNotReadyErrorCode;
    }
    if (status == 404 && msgLower.contains('gradeitem not found')) {
      return gradeItemMissingErrorCode;
    }
    if (codeUpper == 'SCOREEXCEEDSPOINTS' ||
        codeUpper == scoreExceedsPointsErrorCode ||
        msgLower.contains("question's points")) {
      return scoreExceedsPointsErrorCode;
    }
    if (codeUpper == 'SCOREEXCEEDSTOTALPOINTS' ||
        codeUpper == scoreExceedsTotalPointsErrorCode ||
        msgLower.contains('cannot exceed total points')) {
      return scoreExceedsTotalPointsErrorCode;
    }
    if (codeUpper == 'ALREADYPUBLISHED' ||
        codeUpper == alreadyPublishedErrorCode ||
        msgLower.contains('already been published')) {
      if (msgLower.contains('cannot modify a quiz')) {
        return quizAlreadyPublishedErrorCode;
      }
      return alreadyPublishedErrorCode;
    }
    if (codeUpper == 'QUIZALREADYPUBLISHED' ||
        codeUpper == quizAlreadyPublishedErrorCode) {
      return quizAlreadyPublishedErrorCode;
    }
    if (codeUpper == 'QUIZHASSUBMISSIONS' ||
        codeUpper == quizHasSubmissionsErrorCode ||
        msgLower.contains('after students have submitted')) {
      return quizHasSubmissionsErrorCode;
    }
    if (codeUpper == 'ALREADYSUBMITTED' ||
        codeUpper == alreadySubmittedErrorCode ||
        msgLower.contains('already submitted')) {
      return alreadySubmittedErrorCode;
    }
    return rawCode;
  }

  static Map<String, List<String>> _normalizeFieldErrors(
    Map<String, List<String>> raw,
  ) {
    if (raw.isEmpty) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      final rawKey = entry.key.trim();
      final key = rawKey.contains('.') ? rawKey.split('.').last : rawKey;
      final normalized = switch (key.toLowerCase()) {
        'title' => 'title',
        'description' => 'description',
        'startdatetime' => 'startDateTime',
        'durationminutes' => 'durationMinutes',
        'totalpoints' => 'totalPoints',
        'questions' => 'questions',
        _ => rawKey,
      };
      result[normalized] = entry.value;
    }
    return result;
  }
}
