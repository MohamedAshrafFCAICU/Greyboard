import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/models/paginated_result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/device_context_service.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/delete_course_options.dart';
import '../../domain/entities/join_course_result.dart';
import '../../domain/entities/update_course_input.dart';
import '../models/course_detail_model.dart';
import '../models/course_summary_model.dart';
import '../models/create_course_result_model.dart';
import '../models/join_course_result_model.dart';

abstract class ICourseRemoteDataSource {
  Future<List<CourseSummaryModel>> getEnrolledCourses({
    String? search,
    bool isArabic = false,
  });

  Future<List<CourseSummaryModel>> getArchivedCourses({
    String? search,
    bool isArabic = false,
  });

  Future<PaginatedResult<CourseSummaryModel>> getPublicCourses({
    String? search,
    int pageIndex = 1,
    int pageSize = AppConstants.defaultPageSize,
    bool isArabic = false,
  });

  Future<CreateCourseResultModel> createCourse(CreateCourseInput input);

  Future<JoinCourseResultModel> joinCourse(JoinCourseInput input);

  Future<CourseDetailModel> getCourseById(
    String courseId, {
    bool isArabic = false,
  });

  Future<CourseDetailModel> updateCourse(
    UpdateCourseInput input, {
    bool isArabic = false,
  });

  Future<CourseDetailModel> archiveCourse(
    String courseId, {
    bool isArabic = false,
  });

  Future<CourseDetailModel> unarchiveCourse(
    String courseId, {
    bool isArabic = false,
  });

  Future<void> leaveCourse(String courseId);

  Future<DeleteCourseResult> deleteCourse(
    String courseId,
    DeleteCourseOptions options,
  );
}

class CourseRemoteDataSourceImpl implements ICourseRemoteDataSource {
  static const String studentIdRequiredErrorCode = 'STUDENT_ID_REQUIRED';
  static const String studentIdTakenErrorCode = 'STUDENT_ID_TAKEN';
  static const String creatorOnlyErrorCode = 'CREATOR_ONLY';
  static const String courseAlreadyArchivedErrorCode =
      'COURSE_ALREADY_ARCHIVED';
  static const String courseAlreadyActiveErrorCode = 'COURSE_ALREADY_ACTIVE';

  final ApiClient apiClient;
  final DeviceContextService? deviceContextService;

  const CourseRemoteDataSourceImpl({
    required this.apiClient,
    this.deviceContextService,
  });

  @override
  Future<List<CourseSummaryModel>> getEnrolledCourses({
    String? search,
    bool isArabic = false,
  }) async {
    return _fetchCourseList(
      endpoint: ApiConstants.enrolledCourses,
      search: search,
      isArabic: isArabic,
      isArchived: false,
    );
  }

  @override
  Future<List<CourseSummaryModel>> getArchivedCourses({
    String? search,
    bool isArabic = false,
  }) async {
    return _fetchCourseList(
      endpoint: ApiConstants.archivedCourses,
      search: search,
      isArabic: isArabic,
      isArchived: true,
    );
  }

  Future<List<CourseSummaryModel>> _fetchCourseList({
    required String endpoint,
    String? search,
    required bool isArabic,
    required bool isArchived,
  }) async {
    try {
      final cleanSearch = search?.trim();
      final response = await apiClient.dio.get<dynamic>(
        endpoint,
        queryParameters: (cleanSearch != null && cleanSearch.isNotEmpty)
            ? <String, dynamic>{'search': cleanSearch}
            : null,
      );
      final envelope = _parseListEnvelope(
        response.data,
        isArabic: isArabic,
        isArchived: isArchived,
      );
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<PaginatedResult<CourseSummaryModel>> getPublicCourses({
    String? search,
    int pageIndex = 1,
    int pageSize = AppConstants.defaultPageSize,
    bool isArabic = false,
  }) async {
    try {
      final cleanSearch = search?.trim();
      final queryParams = <String, dynamic>{
        'pageIndex': pageIndex < 1 ? 1 : pageIndex,
        'pageSize': pageSize < 1 ? AppConstants.defaultPageSize : pageSize,
        if (cleanSearch != null && cleanSearch.isNotEmpty)
          'search': cleanSearch,
      };
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.publicCourses,
        queryParameters: queryParams,
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected public courses response.');
      }

      final envelope =
          ApiResponse<PaginatedResult<CourseSummaryModel>>.fromJson(data, (
            raw,
          ) {
            if (raw is! Map) {
              throw const FormatException('Expected paginated payload map.');
            }
            return PaginatedResult<CourseSummaryModel>.fromJson(
              Map<String, dynamic>.from(raw),
              (itemJson) => CourseSummaryModel.fromJson(
                Map<String, dynamic>.from(itemJson as Map),
                isArabic: isArabic,
                isArchivedOverride: false,
              ),
            );
          });

      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<CreateCourseResultModel> createCourse(CreateCourseInput input) async {
    try {
      final fields = <String, dynamic>{
        'CourseName': input.courseName.trim(),
        if (input.courseCode != null && input.courseCode!.trim().isNotEmpty)
          'CourseCode': input.courseCode!.trim(),
        if (input.description != null && input.description!.trim().isNotEmpty)
          'Description': input.description!.trim(),
        if (input.maxStudents != null) 'MaxStudents': input.maxStudents,
        if (input.specifiedDomain != null &&
            input.specifiedDomain!.trim().isNotEmpty)
          'SpecifiedDomain': input.specifiedDomain!.trim(),
        if (input.coursePolicy != null && input.coursePolicy!.trim().isNotEmpty)
          'CoursePolicy': input.coursePolicy!.trim(),
        if (input.gradingPolicy != null &&
            input.gradingPolicy!.trim().isNotEmpty)
          'GradingPolicy': input.gradingPolicy!.trim(),
        'IdGenType': input.idGenType.wireValue,
        'AllowWaitlist': input.allowWaitlist,
        'AllowDownloads': input.allowDownloads,
        'RestrictToSingleDevice': input.restrictToSingleDevice,
        'Visibility': input.visibility.wireValue,
        if (input.coverImage == null &&
            input.coverImageUrl != null &&
            input.coverImageUrl!.trim().isNotEmpty)
          'CoverImageUrl': input.coverImageUrl!.trim(),
      };

      final XFile? imageFile = input.coverImage != null
          ? (input.coverImage!.bytes != null
                ? XFile.fromData(
                    input.coverImage!.bytes!,
                    name: input.coverImage!.fileName,
                    path: input.coverImage!.filePath,
                  )
                : XFile(
                    input.coverImage!.filePath,
                    name: input.coverImage!.fileName,
                  ))
          : null;

      final response = await MultipartUploadHelper.postSingleImageMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courses,
        fields: fields,
        imageFile: imageFile,
        fileFieldName: 'coverImage',
        filePrefix: 'course_cover',
        maxBytes: MediaLimits.maxProfilePictureBytes,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected create course response.');
      }

      final envelope = ApiResponse<CreateCourseResultModel>.fromJson(
        data,
        (raw) => CreateCourseResultModel.fromJson(
          Map<String, dynamic>.from(raw as Map),
        ),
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
      throw _toServerException(e);
    }
  }

  @override
  Future<JoinCourseResultModel> joinCourse(JoinCourseInput input) async {
    try {
      final cleanCode = input.generatedCode?.trim();
      final cleanCourseId = input.courseId?.trim();
      final cleanStudentId = input.studentIdInCourse?.trim();

      final deviceId = DeviceContextService.sanitizeHeaderValue(
        deviceContextService?.deviceId ?? apiClient.deviceIdProvider?.call(),
      );
      final deviceName = DeviceContextService.sanitizeHeaderValue(
        deviceContextService?.deviceName ??
            apiClient.deviceNameProvider?.call(),
      );
      final devicePlatform = DeviceContextService.sanitizeHeaderValue(
        deviceContextService?.clientPlatform ??
            apiClient.devicePlatformProvider?.call(),
        maxLength: 64,
      );

      final body = <String, dynamic>{
        if (cleanCode != null && cleanCode.isNotEmpty)
          'generatedCode': cleanCode,
        if (cleanCourseId != null && cleanCourseId.isNotEmpty)
          'courseId': cleanCourseId,
        if (cleanStudentId != null && cleanStudentId.isNotEmpty)
          'studentIdInCourse': cleanStudentId,
        'deviceId': ?deviceId,
        'deviceName': ?deviceName,
        'devicePlatform': ?devicePlatform,
      };

      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.joinCourse,
        data: body,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected join course response.');
      }

      final envelope = ApiResponse<JoinCourseResultModel>.fromJson(
        data,
        (raw) => JoinCourseResultModel.fromJson(
          Map<String, dynamic>.from(raw as Map),
          envelopeMessage: (data['message'] ?? data['Message'])?.toString(),
        ),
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
      throw _toJoinServerException(e);
    }
  }

  @override
  Future<CourseDetailModel> getCourseById(
    String courseId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseById(courseId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected course detail response.');
      }

      final envelope = ApiResponse<CourseDetailModel>.fromJson(
        data,
        (raw) => CourseDetailModel.fromJson(
          Map<String, dynamic>.from(raw as Map),
          isArabic: isArabic,
        ),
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
      throw _toWorkspaceServerException(e);
    }
  }

  @override
  Future<CourseDetailModel> updateCourse(
    UpdateCourseInput input, {
    bool isArabic = false,
  }) async {
    try {
      final fields = <String, dynamic>{
        'CourseName': input.courseName.trim(),
        if (input.courseCode != null && input.courseCode!.trim().isNotEmpty)
          'CourseCode': input.courseCode!.trim(),
        if (input.description != null && input.description!.trim().isNotEmpty)
          'Description': input.description!.trim(),
        if (input.maxStudents != null) 'MaxStudents': input.maxStudents,
        if (input.specifiedDomain != null &&
            input.specifiedDomain!.trim().isNotEmpty)
          'SpecifiedDomain': input.specifiedDomain!.trim(),
        if (input.coursePolicy != null && input.coursePolicy!.trim().isNotEmpty)
          'CoursePolicy': input.coursePolicy!.trim(),
        if (input.gradingPolicy != null &&
            input.gradingPolicy!.trim().isNotEmpty)
          'GradingPolicy': input.gradingPolicy!.trim(),
        'IdGenType': input.idGenType.wireValue,
        'AllowWaitlist': input.allowWaitlist,
        'AllowDownloads': input.allowDownloads,
        'RestrictToSingleDevice': input.restrictToSingleDevice,
        'Visibility': input.visibility.wireValue,
      };

      if (input.coverImage == null) {
        if (input.removeCoverImage) {
          fields['CoverImageUrl'] = '';
        } else if (input.coverImageUrl != null &&
            input.coverImageUrl!.trim().isNotEmpty) {
          fields['CoverImageUrl'] = input.coverImageUrl!.trim();
        } else if (input.existingCoverImageUrl != null &&
            input.existingCoverImageUrl!.trim().isNotEmpty) {
          fields['CoverImageUrl'] = input.existingCoverImageUrl!.trim();
        }
      }

      final XFile? imageFile = input.coverImage != null
          ? (input.coverImage!.bytes != null
                ? XFile.fromData(
                    input.coverImage!.bytes!,
                    name: input.coverImage!.fileName,
                    path: input.coverImage!.filePath,
                  )
                : XFile(
                    input.coverImage!.filePath,
                    name: input.coverImage!.fileName,
                  ))
          : null;

      final response = await MultipartUploadHelper.putSingleImageMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courseById(input.courseId),
        fields: fields,
        imageFile: imageFile,
        fileFieldName: 'coverImage',
        filePrefix: 'course_cover',
        maxBytes: MediaLimits.maxProfilePictureBytes,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected update course response.');
      }

      final envelope = ApiResponse<CourseDetailModel>.fromJson(
        data,
        (raw) => CourseDetailModel.fromJson(
          Map<String, dynamic>.from(raw as Map),
          isArabic: isArabic,
          idGenTypeOverride: input.idGenType,
        ),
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
      throw _toWorkspaceServerException(e);
    }
  }

  @override
  Future<CourseDetailModel> archiveCourse(
    String courseId, {
    bool isArabic = false,
  }) => _postArchiveTransition(
    endpoint: ApiConstants.archiveCourse(courseId),
    isArabic: isArabic,
    isArchivedOverride: true,
  );

  @override
  Future<CourseDetailModel> unarchiveCourse(
    String courseId, {
    bool isArabic = false,
  }) => _postArchiveTransition(
    endpoint: ApiConstants.unarchiveCourse(courseId),
    isArabic: isArabic,
    isArchivedOverride: false,
  );

  Future<CourseDetailModel> _postArchiveTransition({
    required String endpoint,
    required bool isArabic,
    required bool isArchivedOverride,
  }) async {
    try {
      final response = await apiClient.dio.post<dynamic>(endpoint);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected course archive response.');
      }

      final envelope = ApiResponse<CourseDetailModel>.fromJson(
        data,
        (raw) => CourseDetailModel.fromJson(
          Map<String, dynamic>.from(raw as Map),
          isArabic: isArabic,
          isArchivedOverride: isArchivedOverride,
        ),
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
      throw _toArchiveServerException(e);
    }
  }

  @override
  Future<void> leaveCourse(String courseId) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.leaveCourse(courseId),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final envelope = ApiResponse<dynamic>.fromJson(data, (raw) => raw);
        if (!envelope.isSuccess) {
          throw ServerException(
            envelope.message ?? DioErrorParser.serverErrorMessage,
            statusCode: response.statusCode,
            validationErrors: envelope.extractValidationErrors(),
          );
        }
      }
    } on DioException catch (e) {
      throw _toWorkspaceServerException(e);
    }
  }

  @override
  Future<DeleteCourseResult> deleteCourse(
    String courseId,
    DeleteCourseOptions options,
  ) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.courseById(courseId),
        queryParameters: options.toQueryParameters(),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected delete course response.');
      }

      final envelope = ApiResponse<DeleteCourseResult>.fromJson(data, (raw) {
        if (raw is Map) {
          final map = Map<String, dynamic>.from(raw);
          final rawDeleted = map['courseDeleted'] ?? map['CourseDeleted'];
          final deleted = switch (rawDeleted) {
            bool b => b,
            num n => n != 0,
            String s => s.trim().toLowerCase() == 'true' || s.trim() == '1',
            _ => options.deleteCourse,
          };
          return DeleteCourseResult(courseDeleted: deleted);
        }
        return DeleteCourseResult(courseDeleted: options.deleteCourse);
      });
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data ??
          DeleteCourseResult(courseDeleted: options.deleteCourse);
    } on DioException catch (e) {
      throw _toWorkspaceServerException(e);
    }
  }

  ApiResponse<List<CourseSummaryModel>> _parseListEnvelope(
    dynamic rawData, {
    required bool isArabic,
    required bool isArchived,
  }) {
    if (rawData is! Map<String, dynamic>) {
      throw const ServerException('Unexpected courses response.');
    }
    return ApiResponse<List<CourseSummaryModel>>.fromJson(rawData, (raw) {
      if (raw is! List) return const <CourseSummaryModel>[];
      return raw
          .whereType<Map>()
          .map(
            (item) => CourseSummaryModel.fromJson(
              Map<String, dynamic>.from(item),
              isArabic: isArabic,
              isArchivedOverride: isArchived,
            ),
          )
          .toList(growable: false);
    });
  }

  ServerException _toJoinServerException(DioException e) {
    final parsed = DioErrorParser.parse(e);
    final status = parsed.statusCode;
    final msgLower = parsed.message.toLowerCase();

    if (status == 422 || status == 400) {
      final deviceRestrictionCode = CourseForbiddenClassifier.classify(
        statusCode: status,
        errorCode: parsed.code,
        message: parsed.message,
      );
      if (deviceRestrictionCode != null) {
        return ServerException(
          parsed.message,
          statusCode: status,
          errorCode: deviceRestrictionCode,
        );
      }

      final isStudentIdTaken =
          msgLower.contains('student id') &&
          (msgLower.contains('already in use') ||
              msgLower.contains('taken') ||
              msgLower.contains('another student'));
      if (isStudentIdTaken) {
        return ServerException(
          parsed.message,
          statusCode: status,
          errorCode: studentIdTakenErrorCode,
          validationErrors: <String, List<String>>{
            'studentIdInCourse': <String>[parsed.message],
          },
        );
      }

      final isStudentIdRequired =
          msgLower.contains('student id') &&
          (msgLower.contains('requires') || msgLower.contains('required'));
      if (isStudentIdRequired) {
        return StudentIdRequiredException(parsed.message);
      }

      final isEntryCodeRequired =
          msgLower.contains('use the course code') ||
          msgLower.contains('entry code');
      if (isEntryCodeRequired) {
        return EntryCodeRequiredException(parsed.message);
      }
    }

    final normalizedFieldErrors = _normalizeJoinFieldErrors(parsed.fieldErrors);
    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: normalizedFieldErrors.isEmpty
          ? null
          : normalizedFieldErrors,
    );
  }

  static Map<String, List<String>> _normalizeJoinFieldErrors(
    Map<String, List<String>> raw,
  ) {
    if (raw.isEmpty) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.value.isEmpty) continue;
      final lower = entry.key.trim().toLowerCase();
      final canonicalKey = lower.contains('student')
          ? 'studentIdInCourse'
          : entry.key.trim();
      final bucket = result.putIfAbsent(canonicalKey, () => <String>[]);
      for (final msg in entry.value) {
        if (!bucket.contains(msg)) bucket.add(msg);
      }
    }
    return result.map((k, v) => MapEntry(k, List<String>.unmodifiable(v)));
  }

  ServerException _toWorkspaceServerException(DioException e) {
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
        msgLower.contains('course has been deleted') ||
        msgLower.contains('already been deleted');

    if (status == 403 || status == 404 || isCourseDeleted) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }

  ServerException _toArchiveServerException(DioException e) {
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

    final isCreatorOnly =
        status == 403 &&
        (codeUpper == creatorOnlyErrorCode ||
            msgLower.contains('only the course creator') ||
            msgLower.contains('creator can'));
    if (isCreatorOnly) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: creatorOnlyErrorCode,
      );
    }

    final isAlreadyArchived =
        codeUpper == 'COURSEALREADYARCHIVED' ||
        codeUpper == courseAlreadyArchivedErrorCode ||
        msgLower.contains('already archived');
    if (isAlreadyArchived) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: courseAlreadyArchivedErrorCode,
      );
    }

    final isAlreadyActive =
        codeUpper == 'COURSEALREADYACTIVE' ||
        codeUpper == courseAlreadyActiveErrorCode ||
        msgLower.contains('already active');
    if (isAlreadyActive) {
      return ServerException(
        parsed.message,
        statusCode: status,
        errorCode: courseAlreadyActiveErrorCode,
      );
    }

    return _toWorkspaceServerException(e);
  }

  ServerException _toServerException(DioException e) {
    final parsed = DioErrorParser.parse(e);
    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }
}
