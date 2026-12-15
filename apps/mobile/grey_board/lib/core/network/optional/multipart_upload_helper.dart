import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/media_limits.dart';
import '../../errors/failures.dart';
import '../../utils/media_file_validator.dart';
import '../../utils/video_duration_reader.dart';

/// Typed domain failure emitted when client-side pre-upload media validation
/// or upload-time re-validation fails.
class MediaValidationFailure extends Failure {
  final MediaValidationErrorCode code;

  const MediaValidationFailure(
    this.code, [
    super.message = 'Invalid media file',
  ]);

  @override
  List<Object?> get props => [message, code];
}

/// Typed domain failure emitted when Wave 3 multi-media (images/video)
/// pre-upload or upload-time re-validation fails.
class MultiMediaValidationFailure extends Failure {
  final MultiMediaValidationErrorCode code;

  const MultiMediaValidationFailure(
    this.code, [
    super.message = 'Invalid media payload',
  ]);

  @override
  List<Object?> get props => [message, code];
}

/// Optional Plug-in F — Reusable multipart `FormData` builder and dispatcher
/// with magic-byte pre-upload validation and zero `dart:io` dependency.
class MultipartUploadHelper {
  const MultipartUploadHelper();

  /// Re-validates [imageFile] (if non-null) and builds a [FormData] payload
  /// combining [fields] (expanding [Iterable] values into repeated entries)
  /// and the optional single file under [fileFieldName].
  static Future<Either<MediaValidationFailure, FormData>>
  buildSingleImageFormData({
    required Map<String, dynamic> fields,
    XFile? imageFile,
    String fileFieldName = 'image',
    String filePrefix = 'upload',
    int maxBytes = MediaLimits.maxImageBytes,
    int Function()? nowEpochMs,
  }) async {
    final formData = FormData();
    _appendFieldEntries(formData, fields);

    if (imageFile != null) {
      final validation = await MediaFileValidator.validateImage(
        imageFile,
        filePrefix: filePrefix,
        maxBytes: maxBytes,
        nowEpochMs: nowEpochMs,
      );
      if (!validation.isValid) {
        return Left(
          MediaValidationFailure(
            validation.errorCode ?? MediaValidationErrorCode.unreadable,
          ),
        );
      }

      final bytes = await _safeReadAllBytes(imageFile);
      if (bytes == null) {
        return const Left(
          MediaValidationFailure(MediaValidationErrorCode.unreadable),
        );
      }
      if (bytes.isEmpty) {
        return const Left(
          MediaValidationFailure(MediaValidationErrorCode.emptyFile),
        );
      }
      if (bytes.length > maxBytes) {
        return const Left(
          MediaValidationFailure(MediaValidationErrorCode.fileTooLarge),
        );
      }

      formData.files.add(
        MapEntry(
          fileFieldName,
          MultipartFile.fromBytes(
            bytes,
            filename: validation.safeFileName!,
            contentType: DioMediaType.parse(validation.detectedMime!),
          ),
        ),
      );
    }

    return Right(formData);
  }

  /// Re-validates [imageFile], builds `FormData`, and posts it to [endpoint]
  /// via [dio], forwarding [onSendProgress] and [cancelToken].
  static Future<Response<dynamic>> postSingleImageMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    XFile? imageFile,
    String fileFieldName = 'image',
    String filePrefix = 'upload',
    int maxBytes = MediaLimits.maxImageBytes,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) => _dispatchSingleImageMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'POST',
    fields: fields,
    imageFile: imageFile,
    fileFieldName: fileFieldName,
    filePrefix: filePrefix,
    maxBytes: maxBytes,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
    nowEpochMs: nowEpochMs,
  );

  /// Re-validates [imageFile] (if non-null), builds `FormData`, and puts it to
  /// [endpoint] via [dio], forwarding [onSendProgress] and [cancelToken].
  static Future<Response<dynamic>> putSingleImageMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    XFile? imageFile,
    String fileFieldName = 'image',
    String filePrefix = 'upload',
    int maxBytes = MediaLimits.maxImageBytes,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) => _dispatchSingleImageMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'PUT',
    fields: fields,
    imageFile: imageFile,
    fileFieldName: fileFieldName,
    filePrefix: filePrefix,
    maxBytes: maxBytes,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
    nowEpochMs: nowEpochMs,
  );

  static Future<Response<dynamic>> _dispatchSingleImageMultipart({
    required Dio dio,
    required String endpoint,
    required String method,
    required Map<String, dynamic> fields,
    XFile? imageFile,
    required String fileFieldName,
    required String filePrefix,
    required int maxBytes,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) async {
    final formResult = await buildSingleImageFormData(
      fields: fields,
      imageFile: imageFile,
      fileFieldName: fileFieldName,
      filePrefix: filePrefix,
      maxBytes: maxBytes,
      nowEpochMs: nowEpochMs,
    );

    final formData = formResult.fold(
      (failure) => throw failure,
      (data) => data,
    );

    if (method == 'PUT') {
      return dio.put(
        endpoint,
        data: formData,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
    }
    return dio.post(
      endpoint,
      data: formData,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// Re-validates [imageFiles] (up to 10, `<= 5 MB` each, `<= 25 MB` total)
  /// and optional [videoFile] (`<= 30 MB`, `<= 120s`), and builds a streamed
  /// [FormData] using `MultipartFile.fromStream` (`XFile.openRead`, zero
  /// `dart:io`) enforcing the total `<= 60 MB` request payload budget before
  /// dispatching over the network.
  static Future<Either<MultiMediaValidationFailure, FormData>>
  buildMultiMediaFormData({
    required Map<String, dynamic> fields,
    List<XFile> imageFiles = const [],
    XFile? videoFile,
    IVideoDurationReader? durationReader,
    String imageFieldName = 'images',
    String videoFieldName = 'video',
    String imagePrefix = 'img',
    String videoPrefix = 'vid',
    int Function()? nowEpochMs,
  }) async {
    if (imageFiles.length > MediaLimits.maxImagesCount) {
      return const Left(
        MultiMediaValidationFailure(
          MultiMediaValidationErrorCode.tooManyImages,
        ),
      );
    }

    final formData = FormData();
    _appendFieldEntries(formData, fields);

    var totalImageBytes = 0;
    for (var i = 0; i < imageFiles.length; i++) {
      final imageFile = imageFiles[i];
      final validation = await MediaFileValidator.validateImage(
        imageFile,
        filePrefix: '${imagePrefix}_${i + 1}',
        nowEpochMs: nowEpochMs,
      );
      if (!validation.isValid) {
        return Left(
          MultiMediaValidationFailure(
            MultiMediaValidationErrorCode.fromImageError(
              validation.errorCode ?? MediaValidationErrorCode.unreadable,
            ),
          ),
        );
      }

      final sizeBytes = validation.sizeBytes ?? 0;
      totalImageBytes += sizeBytes;
      if (totalImageBytes > MediaLimits.maxTotalImagesBytes) {
        return const Left(
          MultiMediaValidationFailure(
            MultiMediaValidationErrorCode.totalImagesTooLarge,
          ),
        );
      }

      formData.files.add(
        MapEntry(
          imageFieldName,
          MultipartFile.fromStream(
            () => imageFile.openRead(),
            sizeBytes,
            filename: validation.safeFileName!,
            contentType: DioMediaType.parse(validation.detectedMime!),
          ),
        ),
      );
    }

    if (videoFile != null) {
      final videoValidation = await MediaFileValidator.validateVideo(
        videoFile,
        durationReader: durationReader,
        filePrefix: videoPrefix,
        nowEpochMs: nowEpochMs,
      );
      if (!videoValidation.isValid) {
        return Left(
          MultiMediaValidationFailure(
            videoValidation.errorCode ??
                MultiMediaValidationErrorCode.unreadable,
          ),
        );
      }

      final videoBytes = videoValidation.sizeBytes ?? 0;
      formData.files.add(
        MapEntry(
          videoFieldName,
          MultipartFile.fromStream(
            () => videoFile.openRead(),
            videoBytes,
            filename: videoValidation.safeFileName!,
            contentType: DioMediaType.parse(videoValidation.detectedMime!),
          ),
        ),
      );
    }

    if (formData.length > MediaLimits.maxMultipartRequestBytes) {
      return const Left(
        MultiMediaValidationFailure(
          MultiMediaValidationErrorCode.totalRequestTooLarge,
        ),
      );
    }

    return Right(formData);
  }

  /// Re-validates [imageFiles] and optional [videoFile], builds streamed
  /// `FormData`, and posts it to [endpoint] via [dio] with extended upload
  /// timeouts (`5m` send / `2m` receive), [onSendProgress], and [cancelToken].
  static Future<Response<dynamic>> postMultiMediaMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    List<XFile> imageFiles = const [],
    XFile? videoFile,
    IVideoDurationReader? durationReader,
    String imageFieldName = 'images',
    String videoFieldName = 'video',
    String imagePrefix = 'img',
    String videoPrefix = 'vid',
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) => _dispatchMultiMediaMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'POST',
    fields: fields,
    imageFiles: imageFiles,
    videoFile: videoFile,
    durationReader: durationReader,
    imageFieldName: imageFieldName,
    videoFieldName: videoFieldName,
    imagePrefix: imagePrefix,
    videoPrefix: videoPrefix,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
    nowEpochMs: nowEpochMs,
  );

  /// Re-validates [imageFiles] and optional [videoFile], builds streamed
  /// `FormData`, and puts it to [endpoint] via [dio] with extended upload
  /// timeouts (`5m` send / `2m` receive), [onSendProgress], and [cancelToken].
  static Future<Response<dynamic>> putMultiMediaMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    List<XFile> imageFiles = const [],
    XFile? videoFile,
    IVideoDurationReader? durationReader,
    String imageFieldName = 'images',
    String videoFieldName = 'video',
    String imagePrefix = 'img',
    String videoPrefix = 'vid',
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) => _dispatchMultiMediaMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'PUT',
    fields: fields,
    imageFiles: imageFiles,
    videoFile: videoFile,
    durationReader: durationReader,
    imageFieldName: imageFieldName,
    videoFieldName: videoFieldName,
    imagePrefix: imagePrefix,
    videoPrefix: videoPrefix,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
    nowEpochMs: nowEpochMs,
  );

  static Future<Response<dynamic>> _dispatchMultiMediaMultipart({
    required Dio dio,
    required String endpoint,
    required String method,
    required Map<String, dynamic> fields,
    List<XFile> imageFiles = const [],
    XFile? videoFile,
    IVideoDurationReader? durationReader,
    required String imageFieldName,
    required String videoFieldName,
    required String imagePrefix,
    required String videoPrefix,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    int Function()? nowEpochMs,
  }) async {
    final formResult = await buildMultiMediaFormData(
      fields: fields,
      imageFiles: imageFiles,
      videoFile: videoFile,
      durationReader: durationReader,
      imageFieldName: imageFieldName,
      videoFieldName: videoFieldName,
      imagePrefix: imagePrefix,
      videoPrefix: videoPrefix,
      nowEpochMs: nowEpochMs,
    );

    final formData = formResult.fold(
      (failure) => throw failure,
      (data) => data,
    );

    final options = Options(
      sendTimeout: MediaLimits.multipartRequestSendTimeout,
      receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
    );
    if (method == 'PUT') {
      return dio.put(
        endpoint,
        data: formData,
        options: options,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
    }
    return dio.post(
      endpoint,
      data: formData,
      options: options,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// Validates and streams a single general attachment/material (`<= maxSingleFileBytes`)
  /// without loading the whole file into RAM.
  static Future<Either<MediaValidationFailure, FormData>>
  buildSingleAttachmentFormData({
    Map<String, dynamic> fields = const {},
    required XFile file,
    String? fileNameOverride,
    String fileFieldName = 'file',
    int maxSingleFileBytes = MediaLimits.maxVideoBytes,
    int Function(String ext)? maxBytesForExtension,
    Set<String> allowedExtensions = MediaLimits.allowedCourseContentExtensions,
  }) async {
    final validation = await MediaFileValidator.validateAttachment(
      file,
      fileNameOverride: fileNameOverride,
      maxBytes: maxSingleFileBytes,
      maxBytesForExtension: maxBytesForExtension,
      allowedExtensions: allowedExtensions,
    );
    if (!validation.isValid) {
      return Left(
        MediaValidationFailure(
          validation.errorCode ?? MediaValidationErrorCode.unreadable,
        ),
      );
    }

    final sizeBytes = validation.sizeBytes ?? 0;
    final formData = FormData();
    _appendFieldEntries(formData, fields);
    formData.files.add(
      MapEntry(
        fileFieldName,
        MultipartFile.fromStream(
          () => file.openRead(),
          sizeBytes,
          filename: validation.safeFileName!,
          contentType: DioMediaType.parse(validation.detectedMime!),
        ),
      ),
    );
    return Right(formData);
  }

  /// Validates [file], builds streamed `FormData` under [fileFieldName] (`file`),
  /// and posts it to [endpoint] with extended upload timeouts (`15m` send).
  static Future<Response<dynamic>> postSingleAttachmentMultipart({
    required Dio dio,
    required String endpoint,
    Map<String, dynamic> fields = const {},
    required XFile file,
    String? fileNameOverride,
    String fileFieldName = 'file',
    int maxSingleFileBytes = MediaLimits.maxVideoBytes,
    int Function(String ext)? maxBytesForExtension,
    Set<String> allowedExtensions = MediaLimits.allowedCourseContentExtensions,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formResult = await buildSingleAttachmentFormData(
      fields: fields,
      file: file,
      fileNameOverride: fileNameOverride,
      fileFieldName: fileFieldName,
      maxSingleFileBytes: maxSingleFileBytes,
      maxBytesForExtension: maxBytesForExtension,
      allowedExtensions: allowedExtensions,
    );

    final formData = formResult.fold(
      (failure) => throw failure,
      (data) => data,
    );

    return dio.post(
      endpoint,
      data: formData,
      options: Options(
        sendTimeout: MediaLimits.multipartRequestSendTimeout,
        receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
      ),
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// Validates and streams multiple general attachments (`<= 50 MB` each,
  /// `<= 10` files, `<= 100 MB` batch) without loading whole files into RAM.
  ///
  /// Expands [Iterable] values in [fields] (such as `RemoveAttachmentIds`) into
  /// repeated `MapEntry` pairs so ASP.NET `[FromForm] List<Guid>` binds cleanly.
  static Future<Either<MediaValidationFailure, FormData>>
  buildMultiAttachmentFormData({
    required Map<String, dynamic> fields,
    List<XFile> attachments = const [],
    List<String>? fileNameOverrides,
    String fileFieldName = 'attachments',
    int maxFilesCount = MediaLimits.maxAnnouncementAttachmentsCount,
    int maxSingleFileBytes = MediaLimits.maxGeneralFileBytes,
    int maxTotalBytes = MediaLimits.maxAnnouncementBatchBytes,
  }) async {
    if (attachments.length > maxFilesCount) {
      return const Left(
        MediaValidationFailure(MediaValidationErrorCode.fileTooLarge),
      );
    }

    final formData = FormData();
    _appendFieldEntries(formData, fields);

    var totalBytes = 0;
    for (var i = 0; i < attachments.length; i++) {
      final file = attachments[i];
      final overrideName =
          (fileNameOverrides != null && i < fileNameOverrides.length)
          ? fileNameOverrides[i]
          : null;
      final validation = await MediaFileValidator.validateAttachment(
        file,
        fileNameOverride: overrideName,
        maxBytes: maxSingleFileBytes,
      );
      if (!validation.isValid) {
        return Left(
          MediaValidationFailure(
            validation.errorCode ?? MediaValidationErrorCode.unreadable,
          ),
        );
      }

      final sizeBytes = validation.sizeBytes ?? 0;
      totalBytes += sizeBytes;
      if (totalBytes > maxTotalBytes) {
        return const Left(
          MediaValidationFailure(MediaValidationErrorCode.fileTooLarge),
        );
      }

      formData.files.add(
        MapEntry(
          fileFieldName,
          MultipartFile.fromStream(
            () => file.openRead(),
            sizeBytes,
            filename: validation.safeFileName!,
            contentType: DioMediaType.parse(validation.detectedMime!),
          ),
        ),
      );
    }

    return Right(formData);
  }

  /// Validates [attachments], builds streamed `FormData` with field name
  /// [fileFieldName] (`attachments` on `POST`), and posts to [endpoint].
  static Future<Response<dynamic>> postMultiAttachmentMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    List<XFile> attachments = const [],
    List<String>? fileNameOverrides,
    String fileFieldName = 'attachments',
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) => _dispatchMultiAttachmentMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'POST',
    fields: fields,
    attachments: attachments,
    fileNameOverrides: fileNameOverrides,
    fileFieldName: fileFieldName,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
  );

  /// Validates [attachments], builds streamed `FormData` with field name
  /// [fileFieldName] (`newAttachments` on `PUT`) + repeated `RemoveAttachmentIds`,
  /// and puts to [endpoint].
  static Future<Response<dynamic>> putMultiAttachmentMultipart({
    required Dio dio,
    required String endpoint,
    required Map<String, dynamic> fields,
    List<XFile> attachments = const [],
    List<String>? fileNameOverrides,
    String fileFieldName = 'newAttachments',
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) => _dispatchMultiAttachmentMultipart(
    dio: dio,
    endpoint: endpoint,
    method: 'PUT',
    fields: fields,
    attachments: attachments,
    fileNameOverrides: fileNameOverrides,
    fileFieldName: fileFieldName,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
  );

  static Future<Response<dynamic>> _dispatchMultiAttachmentMultipart({
    required Dio dio,
    required String endpoint,
    required String method,
    required Map<String, dynamic> fields,
    required List<XFile> attachments,
    List<String>? fileNameOverrides,
    required String fileFieldName,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formResult = await buildMultiAttachmentFormData(
      fields: fields,
      attachments: attachments,
      fileNameOverrides: fileNameOverrides,
      fileFieldName: fileFieldName,
    );

    final formData = formResult.fold(
      (failure) => throw failure,
      (data) => data,
    );

    final options = Options(
      sendTimeout: MediaLimits.multipartRequestSendTimeout,
      receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
    );
    if (method == 'PUT') {
      return dio.put(
        endpoint,
        data: formData,
        options: options,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
    }
    return dio.post(
      endpoint,
      data: formData,
      options: options,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// Appends [fields] to [formData], expanding [Iterable] values into repeated
  /// `MapEntry` pairs so ASP.NET Core `[FromForm]` binds `List<int>` /
  /// `List<string>` properly.
  static void _appendFieldEntries(
    FormData formData,
    Map<String, dynamic> fields,
  ) {
    fields.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        for (final item in value) {
          if (item != null) {
            formData.fields.add(MapEntry(key, item.toString()));
          }
        }
        return;
      }
      formData.fields.add(MapEntry(key, value.toString()));
    });
  }

  static Future<List<int>?> _safeReadAllBytes(XFile file) async {
    try {
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}
