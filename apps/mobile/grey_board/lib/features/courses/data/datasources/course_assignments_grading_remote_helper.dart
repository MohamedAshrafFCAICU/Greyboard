import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../models/assignment_submission_model.dart';
import '../models/instructor_submission_model.dart';
import 'course_assignments_remote_helper.dart';

/// Isolated HTTP caller for Part A2 instructor submissions, grading,
/// grade publishing, and Tier-1 plagiarism endpoints.
class CourseAssignmentsGradingRemoteHelper {
  const CourseAssignmentsGradingRemoteHelper._();

  static Future<List<AssignmentSubmissionListItemModel>>
  getAssignmentSubmissions(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.assignmentSubmissions(courseId, assignmentId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected submissions response.');
      }
      final envelope =
          ApiResponse<List<AssignmentSubmissionListItemModel>>.fromJson(data, (
            raw,
          ) {
            if (raw is! List) {
              return const <AssignmentSubmissionListItemModel>[];
            }
            return raw
                .whereType<Map>()
                .map(
                  (item) => AssignmentSubmissionListItemModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((s) => s.submissionId.isNotEmpty)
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
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<InstructorSubmissionDetailModel> getInstructorSubmissionDetail(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
    String submissionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.assignmentSubmissionById(
          courseId,
          assignmentId,
          submissionId,
        ),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected submission detail response.');
      }
      final envelope = ApiResponse<InstructorSubmissionDetailModel>.fromJson(
        data,
        (raw) {
          if (raw is! Map) {
            throw const ServerException(
              'Unexpected submission detail payload.',
            );
          }
          return InstructorSubmissionDetailModel.fromJson(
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
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<void> gradeSubmission(
    ApiClient apiClient,
    GradeAssignmentSubmissionInput input,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.gradeAssignmentSubmission(
          input.courseId,
          input.assignmentId,
          input.submissionId,
        ),
        data: <String, dynamic>{'score': input.score},
      );
      AssignmentRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<void> publishGrades(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
  ) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.publishAssignmentGrades(courseId, assignmentId),
      );
      AssignmentRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<PlagiarismReportModel> getPlagiarismReport(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
    String submissionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.assignmentPlagiarismReport(
          courseId,
          assignmentId,
          submissionId,
        ),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected plagiarism report response.');
      }
      final envelope = ApiResponse<PlagiarismReportModel>.fromJson(data, (raw) {
        if (raw is! Map) {
          throw const ServerException('Unexpected plagiarism report payload.');
        }
        return PlagiarismReportModel.fromJson(Map<String, dynamic>.from(raw));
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
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<StudentAssignmentSubmissionModel?> getMySubmission(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.assignmentMySubmission(courseId, assignmentId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected submission response.');
      }
      final envelope = ApiResponse<StudentAssignmentSubmissionModel?>.fromJson(
        data,
        (raw) {
          if (raw == null) return null;
          if (raw is! Map) {
            throw const ServerException('Unexpected submission payload.');
          }
          return StudentAssignmentSubmissionModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
        },
      );
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data;
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<StudentAssignmentSubmissionModel> submitAssignment(
    ApiClient apiClient,
    SubmitAssignmentInput input,
  ) async {
    try {
      final response = await MultipartUploadHelper.postMultiAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.assignmentSubmissions(
          input.courseId,
          input.assignmentId,
        ),
        fields: const <String, dynamic>{},
        attachments: AssignmentRemoteMapper.toXFiles(input.files),
        fileNameOverrides: input.files
            .map((a) => a.fileName)
            .toList(growable: false),
        fileFieldName: 'files',
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected submission response.');
      }
      final envelope = ApiResponse<StudentAssignmentSubmissionModel>.fromJson(
        data,
        (raw) {
          if (raw is! Map) {
            throw const ServerException('Unexpected submission payload.');
          }
          return StudentAssignmentSubmissionModel.fromJson(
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
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<void> deleteMySubmission(
    ApiClient apiClient,
    String courseId,
    String assignmentId,
  ) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.assignmentSubmissions(courseId, assignmentId),
      );
      AssignmentRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  static Future<void> updatePlagiarismStatus(
    ApiClient apiClient,
    UpdatePlagiarismStatusInput input,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.assignmentPlagiarismStatus(
          input.courseId,
          input.assignmentId,
          input.submissionId,
        ),
        data: <String, dynamic>{'isCheated': input.isCheated},
      );
      AssignmentRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }
}
