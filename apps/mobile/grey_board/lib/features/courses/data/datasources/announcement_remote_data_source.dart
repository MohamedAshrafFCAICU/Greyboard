import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../models/announcement_comment_model.dart';
import '../models/announcement_model.dart';

abstract class IAnnouncementRemoteDataSource {
  Future<List<AnnouncementModel>> getAnnouncements(
    String courseId, {
    bool isArabic = false,
  });

  Future<AnnouncementModel> getAnnouncementById(
    String courseId,
    String announcementId, {
    bool isArabic = false,
  });

  Future<AnnouncementModel> createAnnouncement(
    CreateAnnouncementInput input, {
    bool isArabic = false,
  });

  Future<AnnouncementModel> updateAnnouncement(
    UpdateAnnouncementInput input, {
    bool isArabic = false,
  });

  Future<void> deleteAnnouncement(String courseId, String announcementId);

  Future<List<AnnouncementCommentModel>> getComments(
    String courseId,
    String announcementId,
  );

  Future<AnnouncementCommentModel> addComment(CreateCommentInput input);

  Future<AnnouncementCommentModel> updateComment(UpdateCommentInput input);

  Future<void> deleteComment(
    String courseId,
    String announcementId,
    String commentId,
  );

  Future<void> pinComment(
    String courseId,
    String announcementId,
    String commentId,
  );

  Future<void> unpinComment(
    String courseId,
    String announcementId,
    String commentId,
  );
}

class AnnouncementRemoteDataSourceImpl
    implements IAnnouncementRemoteDataSource {
  final ApiClient apiClient;

  const AnnouncementRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<AnnouncementModel>> getAnnouncements(
    String courseId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseAnnouncements(courseId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected announcements response.');
      }

      final envelope = ApiResponse<List<AnnouncementModel>>.fromJson(data, (
        raw,
      ) {
        if (raw is! List) return const <AnnouncementModel>[];
        return raw
            .whereType<Map>()
            .map(
              (item) => AnnouncementModel.fromJson(
                Map<String, dynamic>.from(item),
                fallbackCourseId: courseId,
                isArabic: isArabic,
              ),
            )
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
      throw _toServerException(e, isCourseLevelRead: true);
    }
  }

  @override
  Future<AnnouncementModel> getAnnouncementById(
    String courseId,
    String announcementId, {
    bool isArabic = false,
  }) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseAnnouncementById(courseId, announcementId),
      );
      return _parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: courseId,
        isArabic: isArabic,
      );
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<AnnouncementModel> createAnnouncement(
    CreateAnnouncementInput input, {
    bool isArabic = false,
  }) async {
    try {
      final fields = <String, dynamic>{
        'Title': input.title.trim(),
        'Content': input.content.trim(),
        'IsPinned': input.isPinned,
        'AllowComments': input.allowComments,
      };

      final response = await MultipartUploadHelper.postMultiAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courseAnnouncements(input.courseId),
        fields: fields,
        attachments: _toXFiles(input.attachments),
        fileNameOverrides: input.attachments
            .map((a) => a.fileName)
            .toList(growable: false),
        fileFieldName: 'attachments',
      );

      return _parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<AnnouncementModel> updateAnnouncement(
    UpdateAnnouncementInput input, {
    bool isArabic = false,
  }) async {
    try {
      final fields = <String, dynamic>{
        'Title': input.title.trim(),
        'Content': input.content.trim(),
        'IsPinned': input.isPinned,
        'AllowComments': input.allowComments,
        if (input.removeAttachmentIds.isNotEmpty)
          'RemoveAttachmentIds': input.removeAttachmentIds,
      };

      final response = await MultipartUploadHelper.putMultiAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.courseAnnouncementById(
          input.courseId,
          input.announcementId,
        ),
        fields: fields,
        attachments: _toXFiles(input.newAttachments),
        fileNameOverrides: input.newAttachments
            .map((a) => a.fileName)
            .toList(growable: false),
        fileFieldName: 'newAttachments',
      );

      return _parseDetailResponse(
        response.data,
        statusCode: response.statusCode,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      );
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> deleteAnnouncement(
    String courseId,
    String announcementId,
  ) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.courseAnnouncementById(courseId, announcementId),
      );
      _ensureVoidEnvelopeSuccess(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<List<AnnouncementCommentModel>> getComments(
    String courseId,
    String announcementId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.announcementComments(courseId, announcementId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected comments response.');
      }

      final envelope = ApiResponse<List<AnnouncementCommentModel>>.fromJson(
        data,
        (raw) {
          if (raw is! List) return const <AnnouncementCommentModel>[];
          return raw
              .whereType<Map>()
              .map(
                (item) => AnnouncementCommentModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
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
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<AnnouncementCommentModel> addComment(CreateCommentInput input) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.announcementComments(input.courseId, input.announcementId),
        data: <String, dynamic>{
          'content': input.content.trim(),
          if (input.parentCommentId != null &&
              input.parentCommentId!.trim().isNotEmpty)
            'parentCommentId': input.parentCommentId!.trim(),
        },
      );
      return _parseCommentResponse(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<AnnouncementCommentModel> updateComment(
    UpdateCommentInput input,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.announcementCommentById(
          input.courseId,
          input.announcementId,
          input.commentId,
        ),
        data: <String, dynamic>{'content': input.content.trim()},
      );
      return _parseCommentResponse(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> deleteComment(
    String courseId,
    String announcementId,
    String commentId,
  ) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.announcementCommentById(
          courseId,
          announcementId,
          commentId,
        ),
      );
      _ensureVoidEnvelopeSuccess(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> pinComment(
    String courseId,
    String announcementId,
    String commentId,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.pinAnnouncementComment(
          courseId,
          announcementId,
          commentId,
        ),
      );
      _ensureVoidEnvelopeSuccess(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  @override
  Future<void> unpinComment(
    String courseId,
    String announcementId,
    String commentId,
  ) async {
    try {
      final response = await apiClient.dio.put<dynamic>(
        ApiConstants.unpinAnnouncementComment(
          courseId,
          announcementId,
          commentId,
        ),
      );
      _ensureVoidEnvelopeSuccess(response.data, response.statusCode);
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: false);
    }
  }

  List<XFile> _toXFiles(List<AttachmentUploadInput> inputs) {
    return inputs
        .map(
          (item) => item.filePath.trim().isNotEmpty
              ? XFile(item.filePath, name: item.fileName)
              : XFile.fromData(
                  item.bytes!,
                  path: item.fileName,
                  name: item.fileName,
                ),
        )
        .toList(growable: false);
  }

  AnnouncementModel _parseDetailResponse(
    dynamic rawData, {
    required int? statusCode,
    required String fallbackCourseId,
    required bool isArabic,
  }) {
    if (rawData is! Map<String, dynamic>) {
      throw const ServerException('Unexpected announcement detail response.');
    }

    final envelope = ApiResponse<AnnouncementModel>.fromJson(
      rawData,
      (raw) => AnnouncementModel.fromJson(
        Map<String, dynamic>.from(raw as Map),
        fallbackCourseId: fallbackCourseId,
        isArabic: isArabic,
      ),
    );
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data!;
  }

  AnnouncementCommentModel _parseCommentResponse(
    dynamic rawData,
    int? statusCode,
  ) {
    if (rawData is! Map<String, dynamic>) {
      throw const ServerException('Unexpected comment response.');
    }
    final envelope = ApiResponse<AnnouncementCommentModel>.fromJson(
      rawData,
      (raw) => AnnouncementCommentModel.fromJson(
        Map<String, dynamic>.from(raw as Map),
      ),
    );
    if (!envelope.isSuccess || envelope.data == null) {
      throw ServerException(
        envelope.message ?? DioErrorParser.serverErrorMessage,
        statusCode: statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data!;
  }

  void _ensureVoidEnvelopeSuccess(dynamic rawData, int? statusCode) {
    if (rawData is Map<String, dynamic>) {
      final envelope = ApiResponse<dynamic>.fromJson(rawData, (raw) => raw);
      if (!envelope.isSuccess) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
    }
  }

  ServerException _toServerException(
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
                !msgLower.contains('announcement') &&
                !msgLower.contains('comment') &&
                !msgLower.contains('attachment')));

    final isCourseForbidden =
        status == 403 &&
        (isCourseLevelRead ||
            msgLower.contains('access this course') ||
            msgLower.contains('not enrolled'));

    if (isCourseDeleted || isCourseNotFound || isCourseForbidden) {
      return CourseAccessRevokedException(parsed.message, status);
    }

    final normalizedFields = _normalizeFieldErrors(parsed.fieldErrors);
    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: normalizedFields.isEmpty ? null : normalizedFields,
    );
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
        'content' => 'content',
        'attachments' || 'newattachments' => 'attachments',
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
