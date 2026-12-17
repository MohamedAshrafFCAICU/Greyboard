import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/course_forbidden_classifier.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/course_content_inputs.dart';
import '../models/course_material_model.dart';
import '../models/material_module_model.dart';

abstract class ICourseContentRemoteDataSource {
  Future<List<MaterialModuleModel>> getModulesWithContent(
    String courseId, {
    bool isArabic = false,
  });

  Future<MaterialModuleModel> createModule(
    CreateModuleInput input, {
    bool isArabic = false,
  });

  Future<MaterialModuleModel> updateModule(
    UpdateModuleInput input, {
    bool isArabic = false,
  });

  Future<void> deleteModule(String courseId, String moduleId);

  Future<List<MaterialModuleModel>> reorderModules(
    ReorderModulesInput input, {
    bool isArabic = false,
  });

  Future<CourseMaterialModel> uploadMaterial(UploadMaterialInput input);

  Future<CourseMaterialModel> updateMaterialRestrictions(
    UpdateMaterialRestrictionsInput input,
  );

  Future<void> deleteMaterial(
    String courseId,
    String moduleId,
    String materialId,
  );

  Future<List<CourseMaterialModel>> reorderMaterials(
    ReorderMaterialsInput input,
  );
}

class CourseContentRemoteDataSourceImpl
    implements ICourseContentRemoteDataSource {
  final ApiClient apiClient;

  const CourseContentRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<MaterialModuleModel>> getModulesWithContent(
    String courseId, {
    bool isArabic = false,
  }) => _guard(true, () async {
    final res = await apiClient.dio.get<dynamic>(
      ApiConstants.courseModulesWithContent(courseId),
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected modules response.',
      (raw) => MaterialModuleModel.fromJson(
        raw,
        fallbackCourseId: courseId,
        isArabic: isArabic,
      ),
      (m) => m.moduleId.isNotEmpty,
    );
  });

  @override
  Future<MaterialModuleModel> createModule(
    CreateModuleInput input, {
    bool isArabic = false,
  }) => _guard(false, () async {
    final desc = input.description?.trim();
    final res = await apiClient.dio.post<dynamic>(
      ApiConstants.courseModules(input.courseId),
      data: <String, dynamic>{
        'name': input.name.trim(),
        if (desc != null && desc.isNotEmpty) 'description': desc,
      },
    );
    return _parseSingle(
      res.data,
      res.statusCode,
      'Unexpected module response.',
      (raw) => MaterialModuleModel.fromJson(
        raw,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      ),
    );
  });

  @override
  Future<MaterialModuleModel> updateModule(
    UpdateModuleInput input, {
    bool isArabic = false,
  }) => _guard(false, () async {
    final desc = input.description?.trim();
    final res = await apiClient.dio.put<dynamic>(
      ApiConstants.courseModuleById(input.courseId, input.moduleId),
      data: <String, dynamic>{
        'name': input.name.trim(),
        'description': (desc == null || desc.isEmpty) ? null : desc,
      },
    );
    return _parseSingle(
      res.data,
      res.statusCode,
      'Unexpected module response.',
      (raw) => MaterialModuleModel.fromJson(
        raw,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      ),
    );
  });

  @override
  Future<void> deleteModule(String courseId, String moduleId) =>
      _guard(false, () async {
        final res = await apiClient.dio.delete<dynamic>(
          ApiConstants.courseModuleById(courseId, moduleId),
        );
        _ensureVoidEnvelopeSuccess(res.data, res.statusCode);
      });

  @override
  Future<List<MaterialModuleModel>> reorderModules(
    ReorderModulesInput input, {
    bool isArabic = false,
  }) => _guard(false, () async {
    final res = await apiClient.dio.put<dynamic>(
      ApiConstants.reorderCourseModules(input.courseId),
      data: <String, dynamic>{'moduleIds': input.moduleIds},
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected modules response.',
      (raw) => MaterialModuleModel.fromJson(
        raw,
        fallbackCourseId: input.courseId,
        isArabic: isArabic,
      ),
      (m) => m.moduleId.isNotEmpty,
    );
  });

  @override
  Future<CourseMaterialModel> uploadMaterial(UploadMaterialInput input) async {
    final cancelToken = input.cancelSignal != null ? CancelToken() : null;
    void onSignalCancel() {
      if (cancelToken != null && !cancelToken.isCancelled) {
        cancelToken.cancel('Upload cancelled by user');
      }
    }

    input.cancelSignal?.addListener(onSignalCancel);
    try {
      final file = _toXFile(input.file);
      final res = await MultipartUploadHelper.postSingleAttachmentMultipart(
        dio: apiClient.dio,
        endpoint: ApiConstants.moduleMaterials(input.courseId, input.moduleId),
        fields: <String, dynamic>{
          'isDownloadable': input.isDownloadable,
          'isScreenProtected': input.isScreenProtected,
        },
        file: file,
        fileNameOverride: input.file.fileName,
        fileFieldName: 'file',
        maxSingleFileBytes: MediaLimits.maxVideoBytes,
        maxBytesForExtension: MediaLimits.maxBytesForCourseContentExtension,
        allowedExtensions: MediaLimits.allowedCourseContentExtensions,
        onSendProgress: input.onSendProgress,
        cancelToken: cancelToken,
      );
      final parsed = _parseSingle<CourseMaterialModel>(
        res.data,
        res.statusCode,
        'Unexpected material response.',
        (raw) =>
            CourseMaterialModel.fromJson(raw, fallbackModuleId: input.moduleId),
      );
      return parsed;
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      if (e.response?.statusCode == 413) {
        throw const MediaValidationFailure(
          MediaValidationErrorCode.fileTooLarge,
        );
      }
      throw _toServerException(e, isCourseLevelRead: false);
    } finally {
      input.cancelSignal?.removeListener(onSignalCancel);
    }
  }

  @override
  Future<CourseMaterialModel> updateMaterialRestrictions(
    UpdateMaterialRestrictionsInput input,
  ) => _guard(false, () async {
    final res = await apiClient.dio.patch<dynamic>(
      ApiConstants.moduleMaterialRestrictions(
        input.courseId,
        input.moduleId,
        input.materialId,
      ),
      data: <String, dynamic>{
        'isDownloadable': input.isDownloadable,
        'isScreenProtected': input.isScreenProtected,
      },
    );
    return _parseSingle<CourseMaterialModel>(
      res.data,
      res.statusCode,
      'Unexpected material response.',
      (raw) =>
          CourseMaterialModel.fromJson(raw, fallbackModuleId: input.moduleId),
    );
  });

  @override
  Future<void> deleteMaterial(
    String courseId,
    String moduleId,
    String materialId,
  ) => _guard(false, () async {
    final res = await apiClient.dio.delete<dynamic>(
      ApiConstants.moduleMaterialById(courseId, moduleId, materialId),
    );
    _ensureVoidEnvelopeSuccess(res.data, res.statusCode);
  });

  @override
  Future<List<CourseMaterialModel>> reorderMaterials(
    ReorderMaterialsInput input,
  ) => _guard(false, () async {
    final res = await apiClient.dio.put<dynamic>(
      ApiConstants.reorderModuleMaterials(input.courseId, input.moduleId),
      data: <String, dynamic>{'materialIds': input.materialIds},
    );
    return _parseList(
      res.data,
      res.statusCode,
      'Unexpected content reorder response.',
      (raw) =>
          CourseMaterialModel.fromJson(raw, fallbackModuleId: input.moduleId),
      (m) => m.id.isNotEmpty,
    );
  });

  Future<T> _guard<T>(
    bool isCourseLevelRead,
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw _toServerException(e, isCourseLevelRead: isCourseLevelRead);
    }
  }

  XFile _toXFile(AttachmentUploadInput input) {
    if (input.bytes != null && input.filePath.trim().isEmpty) {
      return XFile.fromData(
        input.bytes!,
        name: input.fileName,
        mimeType: input.mimeType,
      );
    }
    return XFile(
      input.filePath,
      name: input.fileName,
      mimeType: input.mimeType,
    );
  }

  List<T> _parseList<T>(
    dynamic rawData,
    int? statusCode,
    String invalidMessage,
    T Function(Map<String, dynamic>) fromMap,
    bool Function(T) accept,
  ) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(invalidMessage);
    }
    final envelope = ApiResponse<List<T>>.fromJson(rawData, (raw) {
      if (raw is! List) return <T>[];
      return raw
          .whereType<Map>()
          .map((item) => fromMap(Map<String, dynamic>.from(item)))
          .where(accept)
          .toList(growable: false);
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

  T _parseSingle<T>(
    dynamic rawData,
    int? statusCode,
    String invalidMessage,
    T Function(Map<String, dynamic>) fromMap,
  ) {
    if (rawData is! Map<String, dynamic>) {
      throw ServerException(invalidMessage);
    }
    final envelope = ApiResponse<T>.fromJson(
      rawData,
      (raw) => fromMap(Map<String, dynamic>.from(raw as Map)),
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
                !msgLower.contains('module') &&
                !msgLower.contains('material') &&
                !msgLower.contains('content')));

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
        'name' => 'name',
        'description' => 'description',
        'file' => 'file',
        'moduleids' => 'moduleIds',
        'materialids' => 'materialIds',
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
