import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/quiz_grading_inputs.dart';
import '../models/quiz_submission_model.dart';
import 'course_quizzes_remote_helper.dart';

/// Isolated HTTP caller for Part B3 instructor quiz submissions, per-answer
/// grading, overall override, publishing, and Tier-1 proctoring reports/captures.
class CourseQuizzesGradingRemoteHelper {
  const CourseQuizzesGradingRemoteHelper._();

  static Future<List<QuizSubmissionListItemModel>> getQuizSubmissions(
    ApiClient apiClient,
    String courseId,
    String quizId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.quizSubmissions(courseId, quizId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected quiz submissions response.');
      }
      final envelope = ApiResponse<List<QuizSubmissionListItemModel>>.fromJson(
        data,
        (raw) {
          final rawList = raw is Map
              ? (raw['submissions'] ?? raw['Submissions'])
              : raw;
          if (rawList is! List) {
            return const <QuizSubmissionListItemModel>[];
          }
          return rawList
              .whereType<Map>()
              .map(
                (item) => QuizSubmissionListItemModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .where((s) => s.submissionId.isNotEmpty)
              .toList(growable: false);
        },
      );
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

  static Future<QuizSubmissionDetailModel> getQuizSubmissionDetail(
    ApiClient apiClient,
    String courseId,
    String quizId,
    String submissionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.quizSubmissionById(courseId, quizId, submissionId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException(
          'Unexpected quiz submission detail response.',
        );
      }
      final envelope = ApiResponse<QuizSubmissionDetailModel>.fromJson(data, (
        raw,
      ) {
        if (raw is! Map) {
          throw const ServerException(
            'Unexpected quiz submission detail payload.',
          );
        }
        return QuizSubmissionDetailModel.fromJson(
          Map<String, dynamic>.from(raw),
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

  static Future<void> gradeQuestionAnswer(
    ApiClient apiClient,
    GradeQuizQuestionAnswerInput input,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.gradeQuizQuestionAnswer(
          input.courseId,
          input.quizId,
          input.submissionId,
          input.answerId,
        ),
        data: <String, dynamic>{'score': input.score},
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  static Future<void> gradeQuizSubmission(
    ApiClient apiClient,
    GradeQuizSubmissionInput input,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.gradeQuizSubmission(
          input.courseId,
          input.quizId,
          input.submissionId,
        ),
        data: <String, dynamic>{'score': input.score},
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  static Future<void> publishQuizGrades(
    ApiClient apiClient,
    String courseId,
    String quizId,
  ) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.publishQuizGrades(courseId, quizId),
      );
      QuizRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }

  static Future<CheatingDetectionReportModel> getCheatingDetectionReport(
    ApiClient apiClient,
    String courseId,
    String quizId,
    String submissionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.quizCheatingReport(courseId, quizId, submissionId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected cheating report response.');
      }
      final envelope = ApiResponse<CheatingDetectionReportModel>.fromJson(
        data,
        (raw) {
          if (raw is! Map) {
            throw const ServerException('Unexpected cheating report payload.');
          }
          return CheatingDetectionReportModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
        },
      );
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

  static Future<List<ViolationCaptureItemModel>> getViolationCaptures(
    ApiClient apiClient,
    String courseId,
    String quizId,
    String submissionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.quizViolationCaptures(
          courseId,
          quizId,
          submissionId: submissionId,
        ),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected violation captures response.');
      }
      final envelope = ApiResponse<List<ViolationCaptureItemModel>>.fromJson(
        data,
        (raw) {
          if (raw is! List) return const <ViolationCaptureItemModel>[];
          return raw
              .whereType<Map>()
              .map(
                (e) => ViolationCaptureItemModel.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .where((c) => c.fileName.isNotEmpty)
              .toList(growable: false);
        },
      );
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

  static Future<Uint8List> getViolationCaptureBytes(
    ApiClient apiClient,
    String courseId,
    String quizId,
    String fileName,
  ) async {
    try {
      final response = await apiClient.dio.get<List<int>>(
        ApiConstants.quizViolationCaptureFile(courseId, quizId, fileName),
        options: Options(responseType: ResponseType.bytes),
      );
      final raw = response.data;
      if (raw == null || raw.isEmpty) {
        throw const ServerException('Empty violation capture image.');
      }
      return Uint8List.fromList(raw);
    } on DioException catch (e) {
      throw QuizRemoteMapper.toServerException(e, isCourseLevelRead: false);
    }
  }
}
