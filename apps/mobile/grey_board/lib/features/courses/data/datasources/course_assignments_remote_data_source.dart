import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../models/assignment_submission_model.dart';
import '../models/course_assignment_model.dart';
import '../models/instructor_submission_model.dart';
import 'course_assignments_grading_remote_helper.dart';
import 'course_assignments_remote_helper.dart';

abstract class ICourseAssignmentsRemoteDataSource {
  Future<List<CourseAssignmentModel>> getAssignments(
    String courseId, {
    bool isArabic = false,
  });

  Future<CourseAssignmentModel> getAssignmentDetail(
    String courseId,
    String assignmentId, {
    bool isArabic = false,
  });

  Future<CourseAssignmentModel> createAssignment(
    CreateAssignmentInput input, {
    bool isArabic = false,
  });

  Future<CourseAssignmentModel> updateAssignment(
    UpdateAssignmentInput input, {
    bool isArabic = false,
  });

  Future<void> deleteAssignment(String courseId, String assignmentId);

  Future<StudentAssignmentSubmissionModel?> getMySubmission(
    String courseId,
    String assignmentId,
  );

  Future<StudentAssignmentSubmissionModel> submitAssignment(
    SubmitAssignmentInput input,
  );

  Future<void> deleteMySubmission(String courseId, String assignmentId);

  Future<List<AssignmentSubmissionListItemModel>> getAssignmentSubmissions(
    String courseId,
    String assignmentId,
  );

  Future<InstructorSubmissionDetailModel> getInstructorSubmissionDetail(
    String courseId,
    String assignmentId,
    String submissionId,
  );

  Future<void> gradeSubmission(GradeAssignmentSubmissionInput input);

  Future<void> publishGrades(String courseId, String assignmentId);

  Future<PlagiarismReportModel> getPlagiarismReport(
    String courseId,
    String assignmentId,
    String submissionId,
  );

  Future<void> updatePlagiarismStatus(UpdatePlagiarismStatusInput input);
}

class CourseAssignmentsRemoteDataSourceImpl
    implements ICourseAssignmentsRemoteDataSource {
  static const String assignmentDeletedErrorCode =
      AssignmentRemoteMapper.assignmentDeletedErrorCode;
  static const String duplicateSubmissionErrorCode =
      AssignmentRemoteMapper.duplicateSubmissionErrorCode;
  static const String submissionClosedErrorCode =
      AssignmentRemoteMapper.submissionClosedErrorCode;
  static const String latePeriodExpiredErrorCode =
      AssignmentRemoteMapper.latePeriodExpiredErrorCode;
  static const String submissionGradedErrorCode =
      AssignmentRemoteMapper.submissionGradedErrorCode;
  static const String deletionNotAllowedErrorCode =
      AssignmentRemoteMapper.deletionNotAllowedErrorCode;
  static const String deadlineNotPassedErrorCode =
      AssignmentRemoteMapper.deadlineNotPassedErrorCode;
  static const String scoreExceedsMaxErrorCode =
      AssignmentRemoteMapper.scoreExceedsMaxErrorCode;
  static const String alreadyPublishedErrorCode =
      AssignmentRemoteMapper.alreadyPublishedErrorCode;
  static const String gradeItemMissingErrorCode =
      AssignmentRemoteMapper.gradeItemMissingErrorCode;
  static const String plagiarismReportNotReadyErrorCode =
      AssignmentRemoteMapper.plagiarismReportNotReadyErrorCode;
  static const String instructorOnlyErrorCode =
      AssignmentRemoteMapper.instructorOnlyErrorCode;

  final ApiClient apiClient;

  const CourseAssignmentsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<CourseAssignmentModel>> getAssignments(
    String courseId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseAssignments(courseId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected assignments response.');
      }
      final envelope = ApiResponse<List<CourseAssignmentModel>>.fromJson(data, (
        raw,
      ) {
        if (raw is! List) return const <CourseAssignmentModel>[];
        return raw
            .whereType<Map>()
            .map(
              (item) => CourseAssignmentModel.fromJson(
                Map<String, dynamic>.from(item),
                fallbackCourseId: courseId,
                isArabic: isArabic,
              ),
            )
            .where((a) => a.id.isNotEmpty)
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
        isCourseLevelRead: true,
      );
    }
  }

  @override
  Future<CourseAssignmentModel> getAssignmentDetail(
    String courseId,
    String assignmentId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseAssignmentById(courseId, assignmentId),
      );
      return AssignmentRemoteMapper.parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: courseId,
        isArabic: isArabic,
      );
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<CourseAssignmentModel> createAssignment(
    CreateAssignmentInput input, {
    bool isArabic = false,
  }) async {
    try {
      final fields = AssignmentRemoteMapper.buildAssignmentFields(
        title: input.title,
        instructions: input.instructions,
        dueDateUtc: input.dueDateUtc,
        maxPoints: input.maxPoints,
        allowLateSubmission: input.allowLateSubmission,
        latePenaltyDurationDays: input.latePenaltyDurationDays,
        latePenaltyPercentagePerDay: input.latePenaltyPercentagePerDay,
        checkPlagiarism: input.checkPlagiarism,
        plagiarismRiskThreshold: input.plagiarismRiskThreshold,
        isAutoGraded: input.isAutoGraded,
      );

      final response = await MultipartUploadHelper.postMultiAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courseAssignments(input.courseId),
        fields: fields,
        attachments: AssignmentRemoteMapper.toXFiles(input.attachments),
        fileNameOverrides: input.attachments
            .map((a) => a.fileName)
            .toList(growable: false),
        fileFieldName: 'attachments',
      );

      return AssignmentRemoteMapper.parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<CourseAssignmentModel> updateAssignment(
    UpdateAssignmentInput input, {
    bool isArabic = false,
  }) async {
    try {
      final fields = <String, dynamic>{
        ...AssignmentRemoteMapper.buildAssignmentFields(
          title: input.title,
          instructions: input.instructions,
          dueDateUtc: input.dueDateUtc,
          maxPoints: input.maxPoints,
          allowLateSubmission: input.allowLateSubmission,
          latePenaltyDurationDays: input.latePenaltyDurationDays,
          latePenaltyPercentagePerDay: input.latePenaltyPercentagePerDay,
          checkPlagiarism: input.checkPlagiarism,
          plagiarismRiskThreshold: input.plagiarismRiskThreshold,
          isAutoGraded: input.isAutoGraded,
          includeEmptyInstructions: true,
        ),
        if (input.removeAttachmentIds.isNotEmpty)
          'RemoveAttachmentIds': input.removeAttachmentIds,
      };

      final response = await MultipartUploadHelper.putMultiAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courseAssignmentById(
          input.courseId,
          input.assignmentId,
        ),
        fields: fields,
        attachments: AssignmentRemoteMapper.toXFiles(input.newAttachments),
        fileNameOverrides: input.newAttachments
            .map((a) => a.fileName)
            .toList(growable: false),
        fileFieldName: 'newAttachments',
      );

      return AssignmentRemoteMapper.parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw AssignmentRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<void> deleteAssignment(String courseId, String assignmentId) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.courseAssignmentById(courseId, assignmentId),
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

  @override
  Future<StudentAssignmentSubmissionModel?> getMySubmission(
    String courseId,
    String assignmentId,
  ) => CourseAssignmentsGradingRemoteHelper.getMySubmission(
    apiClient,
    courseId,
    assignmentId,
  );

  @override
  Future<StudentAssignmentSubmissionModel> submitAssignment(
    SubmitAssignmentInput input,
  ) => CourseAssignmentsGradingRemoteHelper.submitAssignment(apiClient, input);

  @override
  Future<void> deleteMySubmission(String courseId, String assignmentId) =>
      CourseAssignmentsGradingRemoteHelper.deleteMySubmission(
        apiClient,
        courseId,
        assignmentId,
      );

  @override
  Future<List<AssignmentSubmissionListItemModel>> getAssignmentSubmissions(
    String courseId,
    String assignmentId,
  ) => CourseAssignmentsGradingRemoteHelper.getAssignmentSubmissions(
    apiClient,
    courseId,
    assignmentId,
  );

  @override
  Future<InstructorSubmissionDetailModel> getInstructorSubmissionDetail(
    String courseId,
    String assignmentId,
    String submissionId,
  ) => CourseAssignmentsGradingRemoteHelper.getInstructorSubmissionDetail(
    apiClient,
    courseId,
    assignmentId,
    submissionId,
  );

  @override
  Future<void> gradeSubmission(GradeAssignmentSubmissionInput input) =>
      CourseAssignmentsGradingRemoteHelper.gradeSubmission(apiClient, input);

  @override
  Future<void> publishGrades(String courseId, String assignmentId) =>
      CourseAssignmentsGradingRemoteHelper.publishGrades(
        apiClient,
        courseId,
        assignmentId,
      );

  @override
  Future<PlagiarismReportModel> getPlagiarismReport(
    String courseId,
    String assignmentId,
    String submissionId,
  ) => CourseAssignmentsGradingRemoteHelper.getPlagiarismReport(
    apiClient,
    courseId,
    assignmentId,
    submissionId,
  );

  @override
  Future<void> updatePlagiarismStatus(UpdatePlagiarismStatusInput input) =>
      CourseAssignmentsGradingRemoteHelper.updatePlagiarismStatus(
        apiClient,
        input,
      );
}
