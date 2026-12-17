import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../models/course_assignment_model.dart';

/// Shared request serialization, envelope parsing, and error normalization
/// helpers for [CourseAssignmentsRemoteDataSourceImpl].
class AssignmentRemoteMapper {
  static const String assignmentDeletedErrorCode = 'ASSIGNMENT_DELETED';
  static const String duplicateSubmissionErrorCode = 'DUPLICATE_SUBMISSION';
  static const String submissionClosedErrorCode = 'SUBMISSION_CLOSED';
  static const String latePeriodExpiredErrorCode = 'LATE_PERIOD_EXPIRED';
  static const String submissionGradedErrorCode = 'SUBMISSION_GRADED';
  static const String deletionNotAllowedErrorCode = 'DELETION_NOT_ALLOWED';
  static const String deadlineNotPassedErrorCode = 'DEADLINE_NOT_PASSED';
  static const String scoreExceedsMaxErrorCode = 'SCORE_EXCEEDS_TOTAL_POINTS';
  static const String alreadyPublishedErrorCode = 'ALREADY_PUBLISHED';
  static const String gradeItemMissingErrorCode = 'GRADE_ITEM_NOT_FOUND';
  static const String plagiarismReportNotReadyErrorCode =
      'PLAGIARISM_REPORT_NOT_READY';
  static const String instructorOnlyErrorCode = 'INSTRUCTOR_ONLY';

  const AssignmentRemoteMapper._();

  static Map<String, dynamic> buildAssignmentFields({
    required String title,
    String? instructions,
    required DateTime dueDateUtc,
    required double maxPoints,
    required bool allowLateSubmission,
    int? latePenaltyDurationDays,
    double? latePenaltyPercentagePerDay,
    required bool checkPlagiarism,
    double? plagiarismRiskThreshold,
    required bool isAutoGraded,
    bool includeEmptyInstructions = false,
  }) {
    final trimmedInstructions = instructions?.trim() ?? '';
    return <String, dynamic>{
      'Title': title.trim(),
      if (trimmedInstructions.isNotEmpty)
        'Instructions': trimmedInstructions
      else if (includeEmptyInstructions)
        'Instructions': '',
      'DueDate': dueDateUtc.toUtc().toIso8601String(),
      'MaxPoints': formatDecimalField(maxPoints),
      'AllowLateSubmission': allowLateSubmission,
      if (allowLateSubmission && latePenaltyDurationDays != null)
        'LatePenaltyDurationDays': latePenaltyDurationDays,
      if (allowLateSubmission && latePenaltyPercentagePerDay != null)
        'LatePenaltyPercentagePerDay': formatDecimalField(
          latePenaltyPercentagePerDay,
        ),
      'CheckPlagiarism': checkPlagiarism,
      if (checkPlagiarism && plagiarismRiskThreshold != null)
        'PlagiarismRiskThreshold': formatDecimalField(plagiarismRiskThreshold),
      'IsAutoGraded': isAutoGraded,
    };
  }

  static String formatDecimalField(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  static List<XFile> toXFiles(List<AttachmentUploadInput> inputs) => inputs
      .map(
        (input) => input.bytes != null && input.filePath.trim().isEmpty
            ? XFile.fromData(
                input.bytes!,
                name: input.fileName,
                mimeType: input.mimeType,
              )
            : XFile(
                input.filePath,
                name: input.fileName,
                mimeType: input.mimeType,
              ),
      )
      .toList(growable: false);

  static CourseAssignmentModel parseDetailResponse(
    dynamic data, {
    required int? statusCode,
    required String fallbackCourseId,
    required bool isArabic,
  }) {
    if (data is! Map<String, dynamic>) {
      throw const ServerException('Unexpected assignment detail response.');
    }
    final envelope = ApiResponse<CourseAssignmentModel>.fromJson(data, (raw) {
      if (raw is! Map) {
        throw const ServerException('Unexpected assignment payload.');
      }
      return CourseAssignmentModel.fromJson(
        Map<String, dynamic>.from(raw),
        fallbackCourseId: fallbackCourseId,
        isArabic: isArabic,
      );
    });
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data!;
  }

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
                !msgLower.contains('assignment') &&
                !msgLower.contains('submission') &&
                !msgLower.contains('attachment') &&
                !msgLower.contains('report') &&
                !msgLower.contains('plagiarism') &&
                !msgLower.contains('grade')));

    final isCourseForbidden =
        status == 403 &&
        (isCourseLevelRead ||
            msgLower.contains('access this course') ||
            msgLower.contains('not enrolled'));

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
    if (status == 404 &&
        (msgLower.contains('plagiarism report') ||
            msgLower.contains('report was not found'))) {
      return plagiarismReportNotReadyErrorCode;
    }
    if (codeUpper == 'ASSIGNMENTDELETED' ||
        codeUpper == assignmentDeletedErrorCode ||
        msgLower.contains('assignment has been deleted')) {
      return assignmentDeletedErrorCode;
    }
    if (codeUpper == 'DUPLICATESUBMISSION' ||
        codeUpper == duplicateSubmissionErrorCode ||
        msgLower.contains('already submitted this assignment')) {
      return duplicateSubmissionErrorCode;
    }
    if (codeUpper == 'SUBMISSIONCLOSED' ||
        codeUpper == submissionClosedErrorCode ||
        msgLower.contains('late submissions are not allowed')) {
      return submissionClosedErrorCode;
    }
    if (codeUpper == 'LATEPERIODEXPIRED' ||
        codeUpper == latePeriodExpiredErrorCode ||
        msgLower.contains(
          'late submission period for this assignment has expired',
        )) {
      return latePeriodExpiredErrorCode;
    }
    if (codeUpper == 'SUBMISSIONGRADED' ||
        codeUpper == submissionGradedErrorCode ||
        msgLower.contains('submission that has already been graded')) {
      return submissionGradedErrorCode;
    }
    if (codeUpper == 'DELETIONNOTALLOWED' ||
        codeUpper == deletionNotAllowedErrorCode ||
        msgLower.contains('cannot delete submission after')) {
      return deletionNotAllowedErrorCode;
    }
    if (codeUpper == 'DEADLINENOTPASSED' ||
        codeUpper == deadlineNotPassedErrorCode ||
        msgLower.contains('before the deadline has passed')) {
      return deadlineNotPassedErrorCode;
    }
    if (codeUpper == 'SCOREEXCEEDSTOTALPOINTS' ||
        codeUpper == scoreExceedsMaxErrorCode ||
        msgLower.contains('cannot exceed total points')) {
      return scoreExceedsMaxErrorCode;
    }
    if (codeUpper == 'ALREADYPUBLISHED' ||
        codeUpper == alreadyPublishedErrorCode ||
        msgLower.contains('already been published')) {
      return alreadyPublishedErrorCode;
    }
    if (status == 404 && msgLower.contains('gradeitem not found')) {
      return gradeItemMissingErrorCode;
    }
    return rawCode;
  }

  static Map<String, List<String>> _normalizeFieldErrors(
    Map<String, List<String>> raw,
  ) {
    if (raw.isEmpty) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.value.isEmpty) continue;
      final lower = entry.key.trim().toLowerCase();
      final canonicalKey = switch (lower) {
        'title' => 'title',
        'instructions' => 'instructions',
        'duedate' => 'dueDate',
        'maxpoints' => 'maxPoints',
        'latepenaltydurationdays' => 'latePenaltyDurationDays',
        'latepenaltypercentageperday' => 'latePenaltyPercentagePerDay',
        'plagiarismriskthreshold' => 'plagiarismRiskThreshold',
        'attachments' || 'newattachments' => 'attachments',
        'files' => 'files',
        _ => entry.key.trim(),
      };
      final bucket = result.putIfAbsent(canonicalKey, () => <String>[]);
      for (final msg in entry.value) {
        if (!bucket.contains(msg)) bucket.add(msg);
      }
    }
    return result.map((k, v) => MapEntry(k, List<String>.unmodifiable(v)));
  }
}
