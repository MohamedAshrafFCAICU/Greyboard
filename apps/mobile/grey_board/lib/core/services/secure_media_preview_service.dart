import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/api_constants.dart';
import '../constants/media_limits.dart';
import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';
import '../network/api_client.dart';
import '../network/course_forbidden_classifier.dart';
import '../utils/dio_error_parser.dart';
import '../utils/jwt_claims_decoder.dart';
import '../utils/media_file_validator.dart';
import 'course_cache_security_purger.dart';
import 'device_context_service.dart';
import 'offline_vault_reader.dart';
import 'storage_service.dart';

/// Feature source scope separating Course Content, Announcement, and Classwork disk previews.
enum MediaPreviewScope { content, announcements, classwork }

/// Verified on-disk media file inside app-private ephemeral preview storage.
class LoadedMediaFile {
  final File file;
  final DownloadedMediaKind kind;

  const LoadedMediaFile({required this.file, required this.kind});
}

/// Authenticated HTTP `206` streaming descriptor for large uncached online videos.
class MediaStreamTarget {
  final Uri uri;
  final Map<String, String> headers;

  const MediaStreamTarget({required this.uri, required this.headers});
}

class _ActiveMediaTransfer {
  final String courseId;
  final MediaPreviewScope scope;
  final String itemId;
  final CancelToken cancelToken;

  const _ActiveMediaTransfer({
    required this.courseId,
    required this.scope,
    required this.itemId,
    required this.cancelToken,
  });
}

/// OOM-safe, disk-streaming media loader for protected course videos and audio
/// (`<= 500 MB`), scoped per user, course, and [MediaPreviewScope].
class SecureMediaPreviewService {
  final ApiClient apiClient;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;
  final IOfflineVaultReader? vaultReader;
  final Future<Directory> Function() _tempDirectoryProvider;
  final int maxTotalBytes;
  final int maxFiles;

  final Map<String, Future<LoadedMediaFile>> _inFlight =
      <String, Future<LoadedMediaFile>>{};
  final Map<String, _ActiveMediaTransfer> _activeTransfers =
      <String, _ActiveMediaTransfer>{};

  StreamSubscription<String>? _coursePurgedSub;
  StreamSubscription<String>? _contentPurgedSub;
  StreamSubscription<String>? _announcementsPurgedSub;
  StreamSubscription<String>? _classworkPurgedSub;
  StreamSubscription<({String courseId, List<String> materialIds})>?
  _materialsEvictedSub;

  SecureMediaPreviewService({
    required this.apiClient,
    required this.storageService,
    required this.securityPurger,
    this.vaultReader,
    Future<Directory> Function()? tempDirectoryProvider,
    this.maxTotalBytes = MediaLimits.maxMediaDiskPreviewBytes,
    this.maxFiles = MediaLimits.maxMediaDiskPreviewFiles,
  }) : _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory {
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      (cId) => _cancelTransfers(courseId: cId),
    );
    _contentPurgedSub = securityPurger.contentPurgedEvents.listen(
      (cId) =>
          _cancelTransfers(courseId: cId, scope: MediaPreviewScope.content),
    );
    _announcementsPurgedSub = securityPurger.announcementsPurgedEvents.listen(
      (cId) => _cancelTransfers(
        courseId: cId,
        scope: MediaPreviewScope.announcements,
      ),
    );
    _classworkPurgedSub = securityPurger.classworkPurgedEvents.listen(
      (cId) =>
          _cancelTransfers(courseId: cId, scope: MediaPreviewScope.classwork),
    );
    _materialsEvictedSub = securityPurger.materialsEvictedEvents.listen((evt) {
      for (final id in evt.materialIds) {
        _cancelTransfers(
          courseId: evt.courseId,
          scope: MediaPreviewScope.content,
          itemId: id,
        );
      }
    });
  }

  String _scopeKey(
    String userId,
    String courseId,
    MediaPreviewScope scope,
    String itemId,
  ) => '${userId.trim()}::${courseId.trim()}::${scope.name}::${itemId.trim()}';

  String _positionKey(
    String courseId,
    MediaPreviewScope scope,
    String itemId,
  ) => '${courseId.trim()}::${scope.name}::${itemId.trim()}';

  /// Returns the saved playback position in milliseconds (`> 0`) from
  /// `media_player_state_box`, or `null` when unavailable.
  int? getSavedPositionMsSync({
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
  }) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final iId = itemId.trim();
    if (userId.isEmpty || cId.isEmpty || iId.isEmpty) return null;
    final box = storageService.getUserBox(StorageKeys.mediaPlayerStateBox);
    if (box == null || !box.isOpen) return null;
    final raw = box.get(_positionKey(cId, scope, iId));
    final parsed = raw != null ? int.tryParse(raw.trim()) : null;
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  /// Persists playback progress in `media_player_state_box`, clearing it when
  /// [position] reaches completion (`>= 97%` or within the final 3 seconds).
  Future<void> savePlaybackPosition({
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required Duration position,
    required Duration duration,
  }) async {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final iId = itemId.trim();
    if (userId.isEmpty || cId.isEmpty || iId.isEmpty) return;
    final box = storageService.getUserBox(StorageKeys.mediaPlayerStateBox);
    if (box == null || !box.isOpen) return;

    final key = _positionKey(cId, scope, iId);
    final nearEnd =
        duration > Duration.zero &&
        (position.inMilliseconds >= (duration.inMilliseconds * 0.97).round() ||
            (duration - position) <= const Duration(seconds: 3));
    if (nearEnd) {
      await box.delete(key);
      return;
    }
    if (position.inMilliseconds > 0) {
      await box.put(key, position.inMilliseconds.toString());
    }
  }

  /// Streams (or resolves from disk/offline vault) a validated media file
  /// inside `greyboard_previews/<userId>/<courseId>/<scope>/`.
  Future<LoadedMediaFile> loadMediaFile({
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required String endpointPath,
    required String fileName,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final capturedUserId = storageService.activeUserId;
    if (capturedUserId.isEmpty) {
      throw const CacheException('No active authenticated session.');
    }

    final cId = courseId.trim();
    final iId = itemId.trim();
    final existing = await _findValidatedCachedFile(
      userId: capturedUserId,
      courseId: cId,
      scope: scope,
      itemId: iId,
      fileName: fileName,
    );
    if (existing != null) {
      return existing;
    }

    final flightKey = _scopeKey(capturedUserId, cId, scope, iId);
    if (cancelToken == null && _inFlight.containsKey(flightKey)) {
      return _inFlight[flightKey]!;
    }

    final linkedToken = CancelToken();
    cancelToken?.whenCancel.then((err) {
      if (!linkedToken.isCancelled) linkedToken.cancel(err.error);
    });

    final transferId = '$flightKey::${DateTime.now().microsecondsSinceEpoch}';
    _activeTransfers[transferId] = _ActiveMediaTransfer(
      courseId: cId,
      scope: scope,
      itemId: iId,
      cancelToken: linkedToken,
    );

    final future = _fetchOrDecryptToDisk(
      capturedUserId: capturedUserId,
      courseId: cId,
      scope: scope,
      itemId: iId,
      endpointPath: endpointPath,
      fileName: fileName,
      onProgress: onProgress,
      cancelToken: linkedToken,
    );

    if (cancelToken == null) {
      _inFlight[flightKey] = future;
    }

    try {
      return await future;
    } finally {
      _activeTransfers.remove(transferId);
      if (cancelToken == null) {
        _inFlight.remove(flightKey);
      }
    }
  }

  /// Prepares an authenticated HTTP `206` streaming descriptor for uncached
  /// online videos larger than [MediaLimits.onlineVideoRangeStreamThresholdBytes].
  ///
  /// Returns `null` when playback should use disk caching or `.gbenc` offline
  /// decryption instead (cached preview exists, vaulted offline, size `<= 25 MB`
  /// or unknown, or stream target resolution is unavailable).
  Future<MediaStreamTarget?> prepareOnlineVideoStream({
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required String endpointPath,
    required String fileName,
    required int fileSizeBytes,
    CancelToken? cancelToken,
  }) async {
    if (fileSizeBytes <= MediaLimits.onlineVideoRangeStreamThresholdBytes) {
      return null;
    }

    final capturedUserId = storageService.activeUserId;
    if (capturedUserId.isEmpty) return null;

    final cId = courseId.trim();
    final iId = itemId.trim();
    final existing = await _findValidatedCachedFile(
      userId: capturedUserId,
      courseId: cId,
      scope: scope,
      itemId: iId,
      fileName: fileName,
    );
    if (existing != null) return null;

    if (vaultReader != null &&
        await vaultReader!.hasItem(courseId: cId, itemId: iId)) {
      return null;
    }

    final tokenProbe = cancelToken ?? CancelToken();
    try {
      var token = (await apiClient.tokenStorage.getAccessToken())?.trim();
      final expiresAt = JwtClaimsDecoder.decode(token)?.expiresAt;
      final needsRefresh =
          token == null ||
          token.isEmpty ||
          expiresAt == null ||
          !expiresAt.isAfter(
            DateTime.now().toUtc().add(const Duration(seconds: 60)),
          );

      if (needsRefresh) {
        await apiClient.dio.get<List<int>>(
          endpointPath,
          cancelToken: tokenProbe,
          options: Options(
            responseType: ResponseType.bytes,
            headers: const <String, dynamic>{'Range': 'bytes=0-0'},
          ),
        );
        token = (await apiClient.tokenStorage.getAccessToken())?.trim();
      }

      if (token == null || token.isEmpty || tokenProbe.isCancelled) {
        return null;
      }

      final resolvedUri = RequestOptions(
        baseUrl: apiClient.dio.options.baseUrl,
        path: endpointPath,
      ).uri;
      if (!resolvedUri.hasScheme ||
          (!resolvedUri.isScheme('http') && !resolvedUri.isScheme('https'))) {
        return null;
      }

      final deviceId = DeviceContextService.sanitizeHeaderValue(
        apiClient.deviceIdProvider?.call(),
      );
      final clientPlatform = DeviceContextService.sanitizeHeaderValue(
        apiClient.devicePlatformProvider?.call(),
        maxLength: 64,
      );
      final deviceName = DeviceContextService.sanitizeHeaderValue(
        apiClient.deviceNameProvider?.call(),
      );
      return MediaStreamTarget(
        uri: resolvedUri,
        headers: <String, String>{
          'Authorization': 'Bearer $token',
          if (deviceId != null) ...{
            ApiConstants.deviceIdHeader: deviceId,
            ApiConstants.greyboardDeviceIdHeader: deviceId,
          },
          ApiConstants.greyboardClientHeader: ?clientPlatform,
          ApiConstants.greyboardDeviceNameHeader: ?deviceName,
        },
      );
    } on DioException catch (e) {
      await _rethrowDioMediaError(e, courseId: cId, cancelToken: tokenProbe);
    } on ServerException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  Future<LoadedMediaFile?> _findValidatedCachedFile({
    required String userId,
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required String fileName,
  }) async {
    final file = await _resolveTargetFile(
      userId: userId,
      courseId: courseId,
      scope: scope,
      itemId: itemId,
      fileName: fileName,
    );
    if (!await file.exists()) return null;

    final kind = await MediaFileValidator.classifyDownloadedMediaFile(
      XFile(file.path),
      fileName: fileName,
    );
    if (kind == DownloadedMediaKind.invalid) {
      await _safeDelete(file);
      return null;
    }
    try {
      await file.setLastModified(DateTime.now());
    } catch (_) {}
    return LoadedMediaFile(file: file, kind: kind);
  }

  Future<LoadedMediaFile> _fetchOrDecryptToDisk({
    required String capturedUserId,
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required String endpointPath,
    required String fileName,
    void Function(int received, int total)? onProgress,
    required CancelToken cancelToken,
  }) async {
    final finalFile = await _resolveTargetFile(
      userId: capturedUserId,
      courseId: courseId,
      scope: scope,
      itemId: itemId,
      fileName: fileName,
    );
    await finalFile.parent.create(recursive: true);
    final partFile = File(
      '${finalFile.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );

    String? responseContentType;
    try {
      final hasVault =
          vaultReader != null &&
          await vaultReader!.hasItem(courseId: courseId, itemId: itemId);
      if (hasVault) {
        final decrypted = await vaultReader!.decryptToFile(
          courseId: courseId,
          itemId: itemId,
          destinationFile: partFile,
          onProgress: onProgress,
          cancelToken: cancelToken,
        );
        if (decrypted == null) {
          throw const CacheException('Offline vault item missing.');
        }
      } else {
        final response = await apiClient.dio.download(
          endpointPath,
          partFile.path,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
            headers: const <String, dynamic>{'Accept': '*/*'},
          ),
          onReceiveProgress: onProgress,
          cancelToken: cancelToken,
          deleteOnError: true,
        );
        responseContentType = response.headers.value('content-type');
      }

      if (storageService.activeUserId != capturedUserId ||
          cancelToken.isCancelled) {
        await _safeDelete(partFile);
        throw const CacheException('Session changed or transfer cancelled.');
      }

      final kind = await MediaFileValidator.classifyDownloadedMediaFile(
        XFile(partFile.path),
        fileName: fileName,
        contentType: responseContentType,
      );
      if (kind == DownloadedMediaKind.invalid) {
        await _safeDelete(partFile);
        throw const ServerException('Invalid or unsupported media payload.');
      }

      if (await finalFile.exists()) {
        await _safeDelete(finalFile);
      }
      final moved = await partFile.rename(finalFile.path);
      final userRoot = await _userPreviewsRoot(capturedUserId);
      await _enforceDiskBudget(userRoot, keepPath: moved.path);
      return LoadedMediaFile(file: moved, kind: kind);
    } on DioException catch (e) {
      await _safeDelete(partFile);
      await _rethrowDioMediaError(
        e,
        courseId: courseId,
        cancelToken: cancelToken,
      );
    } catch (_) {
      await _safeDelete(partFile);
      rethrow;
    }
  }

  Future<Never> _rethrowDioMediaError(
    DioException e, {
    required String courseId,
    required CancelToken cancelToken,
  }) async {
    if (e.type == DioExceptionType.cancel || cancelToken.isCancelled) {
      throw e;
    }

    final status = e.response?.statusCode;
    final rawData = e.response?.data;
    final streamError = rawData is ResponseBody
        ? await CourseForbiddenClassifier.extractStreamError(rawData)
        : null;
    final parsed = rawData is ResponseBody ? null : DioErrorParser.parse(e);
    final effectiveMessage = streamError?.message ?? parsed?.message;
    final effectiveCode = streamError?.code ?? parsed?.code;

    final restrictionCode = CourseForbiddenClassifier.classify(
      statusCode: status,
      errorCode: effectiveCode,
      message: effectiveMessage,
    );
    if (restrictionCode != null) {
      throw ServerException(
        effectiveMessage ?? 'Access restricted.',
        statusCode: status,
        errorCode: restrictionCode,
      );
    }

    final codeUpper = effectiveCode?.trim().toUpperCase() ?? '';
    final msgLower = effectiveMessage?.toLowerCase() ?? '';
    final isCourseDeleted =
        (streamError?.isCourseDeleted ?? false) ||
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted');

    if (status == 403 || status == 404 || isCourseDeleted) {
      await securityPurger.purgeCourse(courseId);
      throw CourseAccessRevokedException(
        effectiveMessage ?? 'Course access revoked.',
        status,
      );
    }

    throw ServerException(
      effectiveMessage ?? 'Failed to load media.',
      statusCode: status,
      errorCode: effectiveCode,
    );
  }

  Future<Directory> _userPreviewsRoot(String userId) async {
    final root = await _tempDirectoryProvider();
    final sep = Platform.pathSeparator;
    final sanitizedUser = StorageService.sanitizeUserId(userId);
    return Directory('${root.path}${sep}greyboard_previews$sep$sanitizedUser');
  }

  Future<File> _resolveTargetFile({
    required String userId,
    required String courseId,
    required MediaPreviewScope scope,
    required String itemId,
    required String fileName,
  }) async {
    final userRoot = await _userPreviewsRoot(userId);
    final sep = Platform.pathSeparator;
    final sanitizedCourse = CourseCacheSecurityPurger.sanitizeCourseId(
      courseId,
    );
    final sanitizedItem = CourseCacheSecurityPurger.sanitizeCourseId(itemId);
    final ext = _safeExtension(fileName);
    final leaf = ext.isNotEmpty ? '$sanitizedItem.$ext' : sanitizedItem;
    return File(
      '${userRoot.path}$sep$sanitizedCourse$sep${scope.name}$sep$leaf',
    );
  }

  String _safeExtension(String fileName) {
    final clean = fileName.trim();
    final dot = clean.lastIndexOf('.');
    if (dot < 0 || dot == clean.length - 1) return '';
    return clean
        .substring(dot + 1)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<void> _enforceDiskBudget(
    Directory userRoot, {
    required String keepPath,
  }) async {
    if (!await userRoot.exists()) return;
    final entries = <({File file, int size, DateTime modified})>[];
    var totalBytes = 0;

    await for (final entity in userRoot.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File || entity.path.endsWith('.part')) continue;
      try {
        final stat = await entity.stat();
        totalBytes += stat.size;
        entries.add((file: entity, size: stat.size, modified: stat.modified));
      } catch (_) {}
    }

    if (totalBytes <= maxTotalBytes && entries.length <= maxFiles) return;

    entries.sort((a, b) => a.modified.compareTo(b.modified));
    var count = entries.length;
    for (final entry in entries) {
      if (totalBytes <= maxTotalBytes && count <= maxFiles) break;
      if (entry.file.path == keepPath) continue;
      await _safeDelete(entry.file);
      totalBytes -= entry.size;
      count -= 1;
    }
  }

  void _cancelTransfers({
    required String courseId,
    MediaPreviewScope? scope,
    String? itemId,
  }) {
    final cId = courseId.trim();
    final iId = itemId?.trim();
    for (final t in _activeTransfers.values.toList(growable: false)) {
      if (t.courseId != cId) continue;
      if (scope != null && t.scope != scope) continue;
      if (iId != null && t.itemId != iId) continue;
      if (!t.cancelToken.isCancelled) {
        t.cancelToken.cancel('Purged');
      }
    }
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Cancels all active transfers (e.g. on logout or user switch).
  void clearSession() {
    for (final t in _activeTransfers.values.toList(growable: false)) {
      if (!t.cancelToken.isCancelled) {
        t.cancelToken.cancel('Session cleared');
      }
    }
    _activeTransfers.clear();
    _inFlight.clear();
  }

  Future<void> dispose() async {
    await _coursePurgedSub?.cancel();
    await _contentPurgedSub?.cancel();
    await _announcementsPurgedSub?.cancel();
    await _classworkPurgedSub?.cancel();
    await _materialsEvictedSub?.cancel();
    clearSession();
  }
}
