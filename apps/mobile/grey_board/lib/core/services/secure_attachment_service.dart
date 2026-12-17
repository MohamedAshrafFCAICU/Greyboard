import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../constants/media_limits.dart';
import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';
import '../network/api_client.dart';
import '../network/course_forbidden_classifier.dart';
import '../utils/dio_error_parser.dart';
import '../utils/media_file_validator.dart';
import 'course_cache_security_purger.dart';
import 'offline_vault_reader.dart';
import 'storage_service.dart';

/// Validated, decrypted in-memory attachment payload ready for in-app viewing.
class LoadedAttachmentBytes {
  final Uint8List bytes;
  final DownloadedAttachmentKind kind;
  final String? contentType;

  const LoadedAttachmentBytes({
    required this.bytes,
    required this.kind,
    this.contentType,
  });
}

class _CachedAttachmentEntry {
  final LoadedAttachmentBytes payload;
  final String courseId;
  final String userId;

  const _CachedAttachmentEntry({
    required this.payload,
    required this.courseId,
    required this.userId,
  });

  int get byteLength => payload.bytes.length;
}

/// Fail-closed, authenticated attachment loader with magic-byte validation and
/// a session-scoped bounded in-memory LRU cache (`<= 20` items / `<= 48 MB`).
///
/// Never writes private course attachment bytes to public storage or OS Downloads.
class SecureAttachmentService {
  final ApiClient apiClient;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;
  final IOfflineVaultReader? vaultReader;
  final int maxEntries;
  final int maxTotalBytes;

  final LinkedHashMap<String, _CachedAttachmentEntry> _lruCache =
      LinkedHashMap<String, _CachedAttachmentEntry>();
  final Map<String, Future<LoadedAttachmentBytes>> _inFlight =
      <String, Future<LoadedAttachmentBytes>>{};
  int _currentBytes = 0;
  StreamSubscription<String>? _coursePurgedSub;
  StreamSubscription<({String courseId, List<String> materialIds})>?
  _materialsEvictedSub;

  SecureAttachmentService({
    required this.apiClient,
    required this.storageService,
    required this.securityPurger,
    this.vaultReader,
    this.maxEntries = MediaLimits.maxAttachmentMemoryCacheEntries,
    this.maxTotalBytes = MediaLimits.maxAttachmentMemoryCacheBytes,
  }) {
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(evictCourse);
    _materialsEvictedSub = securityPurger.materialsEvictedEvents.listen((
      event,
    ) {
      for (final id in event.materialIds) {
        evictAttachment(event.courseId, id);
      }
    });
  }

  String _cacheKey(String userId, String courseId, String attachmentId) =>
      '${userId.trim()}::${courseId.trim()}::${attachmentId.trim()}';

  /// Returns synchronously cached attachment bytes if still valid for the
  /// active user, promoting the entry to MRU.
  LoadedAttachmentBytes? getCachedSync({
    required String courseId,
    required String attachmentId,
  }) {
    final userId = storageService.activeUserId;
    if (userId.isEmpty) return null;
    final key = _cacheKey(userId, courseId, attachmentId);
    final entry = _lruCache.remove(key);
    if (entry == null) return null;
    _lruCache[key] = entry;
    return entry.payload;
  }

  /// Returns the last-read PDF page (`>= 1`) stored in user-scoped encrypted
  /// Hive (`pdf_reader_state_box`) synchronously, or `null` when unavailable.
  int? getSavedPdfPageSync({
    required String courseId,
    required String attachmentId,
  }) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final aId = attachmentId.trim();
    if (userId.isEmpty || cId.isEmpty || aId.isEmpty) return null;
    final box = storageService.getUserBox(StorageKeys.pdfReaderStateBox);
    if (box == null || !box.isOpen) return null;
    final raw = box.get('$cId::$aId');
    final parsed = raw != null ? int.tryParse(raw.trim()) : null;
    return (parsed != null && parsed >= 1) ? parsed : null;
  }

  /// Persists the last-read PDF page (`>= 1`) inside user-scoped encrypted
  /// Hive (`pdf_reader_state_box`). Safe no-op when box or session is closed.
  Future<void> savePdfPage({
    required String courseId,
    required String attachmentId,
    required int page,
  }) async {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final aId = attachmentId.trim();
    if (userId.isEmpty || cId.isEmpty || aId.isEmpty || page < 1) return;
    final box = storageService.getUserBox(StorageKeys.pdfReaderStateBox);
    if (box == null || !box.isOpen) return;
    await box.put('$cId::$aId', page.toString());
  }

  /// Downloads authenticated raw bytes directly from [endpointPath] (for
  /// explicit OS "Save to Device" exports using `?mode=download`) without
  /// consulting or mutating the in-memory preview cache.
  Future<Uint8List> downloadBytesForDeviceExport({
    required String courseId,
    required String endpointPath,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await apiClient.dio.get<List<int>>(
        endpointPath,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
          headers: const <String, dynamic>{'Accept': '*/*'},
        ),
        onReceiveProgress: onProgress,
        cancelToken: cancelToken,
      );
      final rawBytes = response.data;
      if (rawBytes == null || rawBytes.isEmpty) {
        throw const ServerException('Empty attachment response.');
      }
      return rawBytes is Uint8List ? rawBytes : Uint8List.fromList(rawBytes);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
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
        throw ServerException(
          parsed.message,
          statusCode: status,
          errorCode: restrictionCode,
        );
      }

      final isCourseDeleted =
          codeUpper == 'COURSE_DELETED' ||
          codeUpper == 'COURSEDELETED' ||
          msgLower.contains('course has been deleted');
      if (status == 403 || status == 404 || isCourseDeleted) {
        await securityPurger.purgeCourse(courseId);
        evictCourse(courseId);
        throw CourseAccessRevokedException(parsed.message, status);
      }
      throw ServerException(
        parsed.message,
        statusCode: status,
        errorCode: parsed.code,
      );
    }
  }

  /// Downloads, magic-byte-validates, and caches attachment bytes in memory.
  ///
  /// Throws [CourseAccessRevokedException] (and triggers [CourseCacheSecurityPurger.purgeCourse])
  /// when the backend returns `403`, `404`, or `CourseDeleted`.
  Future<LoadedAttachmentBytes> loadAttachmentBytes({
    required String courseId,
    required String endpointPath,
    required String attachmentId,
    required String fileName,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final trimmedCourseId = courseId.trim();
    final trimmedAttId = attachmentId.trim();
    final capturedUserId = storageService.activeUserId;

    final cached = getCachedSync(
      courseId: trimmedCourseId,
      attachmentId: trimmedAttId,
    );
    if (cached != null) {
      return cached;
    }

    if (vaultReader != null &&
        await vaultReader!.hasItem(
          courseId: trimmedCourseId,
          itemId: trimmedAttId,
        )) {
      final vaultBytes = await vaultReader!.readDecryptedBytes(
        courseId: trimmedCourseId,
        itemId: trimmedAttId,
      );
      if (vaultBytes != null && vaultBytes.isNotEmpty) {
        final kind = MediaFileValidator.classifyDownloadedBytes(
          vaultBytes,
          fileName: fileName,
        );
        if (kind != DownloadedAttachmentKind.invalid) {
          final loaded = LoadedAttachmentBytes(bytes: vaultBytes, kind: kind);
          if (capturedUserId.isNotEmpty &&
              storageService.activeUserId == capturedUserId) {
            _putInCache(
              key: _cacheKey(capturedUserId, trimmedCourseId, trimmedAttId),
              entry: _CachedAttachmentEntry(
                payload: loaded,
                courseId: trimmedCourseId,
                userId: capturedUserId,
              ),
            );
          }
          return loaded;
        }
      }
    }

    final key = _cacheKey(capturedUserId, trimmedCourseId, trimmedAttId);
    if (cancelToken == null && _inFlight.containsKey(key)) {
      return _inFlight[key]!;
    }

    final future = _fetchAndValidate(
      key: key,
      capturedUserId: capturedUserId,
      courseId: trimmedCourseId,
      endpointPath: endpointPath,
      fileName: fileName,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    if (cancelToken == null) {
      _inFlight[key] = future;
    }

    try {
      return await future;
    } finally {
      if (cancelToken == null) {
        _inFlight.remove(key);
      }
    }
  }

  Future<LoadedAttachmentBytes> _fetchAndValidate({
    required String key,
    required String capturedUserId,
    required String courseId,
    required String endpointPath,
    required String fileName,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await apiClient.dio.get<List<int>>(
        endpointPath,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
          headers: const <String, dynamic>{'Accept': '*/*'},
        ),
        onReceiveProgress: onProgress,
        cancelToken: cancelToken,
      );

      if (capturedUserId.isNotEmpty &&
          storageService.activeUserId != capturedUserId) {
        throw const CacheException('Session changed mid-flight.');
      }

      final rawBytes = response.data;
      if (rawBytes == null || rawBytes.isEmpty) {
        throw const ServerException('Empty attachment response.');
      }

      final bytes = rawBytes is Uint8List
          ? rawBytes
          : Uint8List.fromList(rawBytes);
      final contentType = response.headers.value('content-type');
      final kind = MediaFileValidator.classifyDownloadedBytes(
        bytes,
        fileName: fileName,
        contentType: contentType,
      );

      if (kind == DownloadedAttachmentKind.invalid) {
        throw const ServerException(
          'Invalid or unsupported attachment payload.',
        );
      }

      final payload = LoadedAttachmentBytes(
        bytes: bytes,
        kind: kind,
        contentType: contentType,
      );

      if (capturedUserId.isNotEmpty) {
        _putInCache(
          key: key,
          entry: _CachedAttachmentEntry(
            payload: payload,
            courseId: courseId,
            userId: capturedUserId,
          ),
        );
      }

      return payload;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        rethrow;
      }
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
        throw ServerException(
          parsed.message,
          statusCode: status,
          errorCode: restrictionCode,
        );
      }

      final isCourseDeleted =
          codeUpper == 'COURSE_DELETED' ||
          codeUpper == 'COURSEDELETED' ||
          msgLower.contains('course has been deleted');

      if (status == 403 || status == 404 || isCourseDeleted) {
        await securityPurger.purgeCourse(courseId);
        evictCourse(courseId);
        throw CourseAccessRevokedException(parsed.message, status);
      }

      throw ServerException(
        parsed.message,
        statusCode: parsed.statusCode,
        errorCode: parsed.code,
      );
    }
  }

  void _putInCache({
    required String key,
    required _CachedAttachmentEntry entry,
  }) {
    if (entry.byteLength > maxTotalBytes) {
      return;
    }

    final existing = _lruCache.remove(key);
    if (existing != null) {
      _currentBytes -= existing.byteLength;
    }

    while (_lruCache.isNotEmpty &&
        (_lruCache.length >= maxEntries ||
            _currentBytes + entry.byteLength > maxTotalBytes)) {
      final oldestKey = _lruCache.keys.first;
      final removed = _lruCache.remove(oldestKey);
      if (removed != null) {
        _currentBytes -= removed.byteLength;
      }
    }

    _lruCache[key] = entry;
    _currentBytes += entry.byteLength;
  }

  /// Evicts a single cached attachment/material belonging to [courseId] and
  /// [attachmentId] from the in-memory LRU cache (across any user key).
  void evictAttachment(String courseId, String attachmentId) {
    final cId = courseId.trim();
    final aId = attachmentId.trim();
    if (cId.isEmpty || aId.isEmpty) return;

    final suffix = '::$cId::$aId';
    final keysToRemove = _lruCache.keys
        .where((k) => k.endsWith(suffix))
        .toList(growable: false);
    for (final key in keysToRemove) {
      final removed = _lruCache.remove(key);
      if (removed != null) {
        _currentBytes -= removed.byteLength;
      }
    }
  }

  /// Evicts all cached attachment bytes belonging to [courseId].
  void evictCourse(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;

    final keysToRemove = _lruCache.entries
        .where((e) => e.value.courseId == trimmed)
        .map((e) => e.key)
        .toList(growable: false);

    for (final key in keysToRemove) {
      final removed = _lruCache.remove(key);
      if (removed != null) {
        _currentBytes -= removed.byteLength;
      }
    }
  }

  /// Immediately clears all cached attachment bytes from RAM (logout / switch).
  void clearAll() {
    _lruCache.clear();
    _inFlight.clear();
    _currentBytes = 0;
  }

  Future<void> dispose() async {
    await _coursePurgedSub?.cancel();
    await _materialsEvictedSub?.cancel();
    clearAll();
  }
}
