import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../../domain/entities/quiz_grading_inputs.dart';
import '../models/course_quiz_model.dart';
import '../models/quiz_submission_model.dart';
import 'course_quizzes_grading_remote_helper.dart';
import 'course_quizzes_remote_helper.dart';

abstract class ICourseQuizzesRemoteDataSource {
  Future<List<CourseQuizModel>> getQuizzes(
    String courseId, {
    bool isArabic = false,
  });

  Future<QuizDetailModel> getQuizDetail(
    String courseId,
    String quizId, {
    bool isArabic = false,
  });

  Future<void> createQuiz(CreateQuizInput input);

  Future<void> updateQuiz(UpdateQuizInput input);

  Future<void> deleteQuiz(String courseId, String quizId);

  Future<void> submitQuiz(SubmitQuizInput input);

  Future<List<QuizSubmissionListItemModel>> getQuizSubmissions(
    String courseId,
    String quizId,
  );

  Future<QuizSubmissionDetailModel> getQuizSubmissionDetail(
    String courseId,
    String quizId,
    String submissionId,
  );

  Future<void> gradeQuestionAnswer(GradeQuizQuestionAnswerInput input);

  Future<void> gradeQuizSubmission(GradeQuizSubmissionInput input);

  Future<void> publishQuizGrades(String courseId, String quizId);

  Future<CheatingDetectionReportModel> getCheatingDetectionReport(
    String courseId,
    String quizId,
    String submissionId,
  );

  Future<List<ViolationCaptureItemModel>> getViolationCaptures(
    String courseId,
    String quizId,
    String submissionId,
  );

  Future<Uint8List> getViolationCaptureBytes(
    String courseId,
    String quizId,
    String fileName,
  );
}

class CourseQuizzesRemoteDataSourceImpl
    implements ICourseQuizzesRemoteDataSource {
  static const String cheatDetectionChangeNotAllowedErrorCode =
      QuizRemoteMapper.cheatDetectionChangeNotAllowedErrorCode;
  static const String quizNotActiveErrorCode =
      QuizRemoteMapper.quizNotActiveErrorCode;
  static const String quizDeletedErrorCode =
      QuizRemoteMapper.quizDeletedErrorCode;
  static const String instructorOnlyErrorCode =
      QuizRemoteMapper.instructorOnlyErrorCode;
  static const String quizEndedErrorCode = QuizRemoteMapper.quizEndedErrorCode;
  static const String quizNotLaunchedErrorCode =
      QuizRemoteMapper.quizNotLaunchedErrorCode;
  static const String alreadySubmittedErrorCode =
      QuizRemoteMapper.alreadySubmittedErrorCode;
  static const String quizNotAvailableErrorCode =
      QuizRemoteMapper.quizNotAvailableErrorCode;
  static const String scoreExceedsPointsErrorCode =
      QuizRemoteMapper.scoreExceedsPointsErrorCode;
  static const String scoreExceedsTotalPointsErrorCode =
      QuizRemoteMapper.scoreExceedsTotalPointsErrorCode;
  static const String alreadyPublishedErrorCode =
      QuizRemoteMapper.alreadyPublishedErrorCode;
  static const String cheatingReportNotReadyErrorCode =
      QuizRemoteMapper.cheatingReportNotReadyErrorCode;
  static const String gradeItemMissingErrorCode =
      QuizRemoteMapper.gradeItemMissingErrorCode;
  static const String quizHasSubmissionsErrorCode =
      QuizRemoteMapper.quizHasSubmissionsErrorCode;
  static const String quizAlreadyPublishedErrorCode =
      QuizRemoteMapper.quizAlreadyPublishedErrorCode;

  final ApiClient apiClient;

  const CourseQuizzesRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<CourseQuizModel>> getQuizzes(
    String courseId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseQuizzes(courseId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected quizzes response.');
      }
      final envelope = ApiResponse<List<CourseQuizModel>>.fromJson(data, (raw) {
        if (raw is! List) return const <CourseQuizModel>[];
        return raw
            .whereType<Map>()
            .map(
              (item) => CourseQuizModel.fromJson(
                Map<String, dynamic>.from(item),
                fallbackCourseId: courseId,
                isArabic: isArabic,
              ),
            )
            .where((q) => q.id.isNotEmpty)
            .toList(growable: false);
      });
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: true);
    }
  }

  @override
  Future<QuizDetailModel> getQuizDetail(
    String courseId,
    String quizId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseQuizById(courseId, quizId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected quiz detail response.');
      }
      final envelope = ApiResponse<QuizDetailModel>.fromJson(data, (raw) {
        if (raw is! Map) {
          throw const ServerException('Unexpected quiz detail payload.');
        }
        return QuizDetailModel.fromJson(
          Map<String, dynamic>.from(raw),
          fallbackCourseId: courseId,
          isArabic: isArabic,
        );
      });
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> createQuiz(CreateQuizInput input) async {
    try {
      final formData = await QuizRemoteMapper.buildQuizFormData(
        title: input.title,
        description: input.description,
        startDateTimeUtc: input.startDateTimeUtc,
        durationMinutes: input.durationMinutes,
        totalPoints: input.totalPoints,
        quizType: input.quizType,
        randomizeQuestions: input.randomizeQuestions,
        showCorrectAnswers: input.showCorrectAnswers,
        enableAutoGradingForWrittenQuestions:
            input.enableAutoGradingForWrittenQuestions,
        enableCheatDetection: input.enableCheatDetection,
        questions: input.questions,
      );
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.courseQuizzes(input.courseId),
        data: formData,
        options: Options(
          sendTimeout: MediaLimits.multipartRequestSendTimeout,
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
        ),
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> updateQuiz(UpdateQuizInput input) async {
    try {
      final formData = await QuizRemoteMapper.buildQuizFormData(
        quizId: input.quizId,
        title: input.title,
        description: input.description,
        startDateTimeUtc: input.startDateTimeUtc,
        durationMinutes: input.durationMinutes,
        totalPoints: input.totalPoints,
        quizType: input.quizType,
        randomizeQuestions: input.randomizeQuestions,
        showCorrectAnswers: input.showCorrectAnswers,
        enableAutoGradingForWrittenQuestions:
            input.enableAutoGradingForWrittenQuestions,
        enableCheatDetection: input.enableCheatDetection,
        questions: input.questions,
        includeEmptyDescription: true,
      );
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.courseQuizzes(input.courseId),
        data: formData,
        options: Options(
          sendTimeout: MediaLimits.multipartRequestSendTimeout,
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
        ),
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> deleteQuiz(String courseId, String quizId) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.courseQuizById(courseId, quizId),
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> submitQuiz(SubmitQuizInput input) async {
    try {
      final formData = await QuizRemoteMapper.buildSubmitQuizFormData(input);
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.submitQuiz(input.courseId, input.quizId),
        data: formData,
        options: Options(
          sendTimeout: MediaLimits.multipartRequestSendTimeout,
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
        ),
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<List<QuizSubmissionListItemModel>> getQuizSubmissions(
    String courseId,
    String quizId,
  ) => CourseQuizzesGradingRemoteHelper.getQuizSubmissions(
    apiClient,
    courseId,
    quizId,
  );

  @override
  Future<QuizSubmissionDetailModel> getQuizSubmissionDetail(
    String courseId,
    String quizId,
    String submissionId,
  ) => CourseQuizzesGradingRemoteHelper.getQuizSubmissionDetail(
    apiClient,
    courseId,
    quizId,
    submissionId,
  );

  @override
  Future<void> gradeQuestionAnswer(GradeQuizQuestionAnswerInput input) =>
      CourseQuizzesGradingRemoteHelper.gradeQuestionAnswer(apiClient, input);

  @override
  Future<void> gradeQuizSubmission(GradeQuizSubmissionInput input) =>
      CourseQuizzesGradingRemoteHelper.gradeQuizSubmission(apiClient, input);

  @override
  Future<void> publishQuizGrades(String courseId, String quizId) =>
      CourseQuizzesGradingRemoteHelper.publishQuizGrades(
        apiClient,
        courseId,
        quizId,
      );

  @override
  Future<CheatingDetectionReportModel> getCheatingDetectionReport(
    String courseId,
    String quizId,
    String submissionId,
  ) => CourseQuizzesGradingRemoteHelper.getCheatingDetectionReport(
    apiClient,
    courseId,
    quizId,
    submissionId,
  );

  @override
  Future<List<ViolationCaptureItemModel>> getViolationCaptures(
    String courseId,
    String quizId,
    String submissionId,
  ) => CourseQuizzesGradingRemoteHelper.getViolationCaptures(
    apiClient,
    courseId,
    quizId,
    submissionId,
  );

  @override
  Future<Uint8List> getViolationCaptureBytes(
    String courseId,
    String quizId,
    String fileName,
  ) => CourseQuizzesGradingRemoteHelper.getViolationCaptureBytes(
    apiClient,
    courseId,
    quizId,
    fileName,
  );
}
