import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/media_limits.dart';
import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';
import '../network/api_client.dart';
import '../sync/async_lock.dart';
import 'course_cache_security_purger.dart';
import 'gbenc_chunk_cipher.dart';
import 'offline_vault_download_helper.dart';
import 'offline_vault_manifest.dart';
import 'offline_vault_reader.dart';
import 'storage_service.dart';

/// App-private AES-256-GCM `.gbenc` offline vault engine implementing
/// [IOfflineVaultReader].
///
/// Files are stored under:
/// `getApplicationSupportDirectory()/greyboard_vault/<userId>/<courseId>/<scope>/<itemId>.gbenc`
/// encrypted with a strictly user-scoped 256-bit key in [FlutterSecureStorage].
class EncryptedCourseVaultService implements IOfflineVaultReader {
  final ApiClient apiClient;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;
  final FlutterSecureStorage secureStorage;
  final GbencChunkCipher cipher;
  final Future<Directory> Function() _supportDirectoryProvider;

  final AsyncLock _manifestLock = AsyncLock();
  final StreamController<String> _vaultChangedController =
      StreamController<String>.broadcast();
  StreamSubscription<String>? _coursePurgedSub;
  StreamSubscription<String>? _contentPurgedSub;
  StreamSubscription<String>? _announcementsPurgedSub;
  StreamSubscription<String>? _classworkPurgedSub;
  StreamSubscription<({String courseId, List<String> materialIds})>?
  _materialsEvictedSub;

  EncryptedCourseVaultService({
    required this.apiClient,
    required this.storageService,
    required this.securityPurger,
    required this.secureStorage,
    this.cipher = const GbencChunkCipher(),
    Future<Directory> Function()? supportDirectoryProvider,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory {
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(_emitChange);
    _contentPurgedSub = securityPurger.contentPurgedEvents.listen(_emitChange);
    _announcementsPurgedSub = securityPurger.announcementsPurgedEvents.listen(
      _emitChange,
    );
    _classworkPurgedSub = securityPurger.classworkPurgedEvents.listen(
      _emitChange,
    );
    _materialsEvictedSub = securityPurger.materialsEvictedEvents.listen(
      (e) => _emitChange(e.courseId),
    );
  }

  /// Emits `courseId` whenever `.gbenc` items or `offline_vault_index_box`
  /// change (download completion, selective delete, or Tier-3 purge).
  Stream<String> get vaultChangedEvents => _vaultChangedController.stream;

  void _emitChange(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isNotEmpty && !_vaultChangedController.isClosed) {
      _vaultChangedController.add(trimmed);
    }
  }

  /// Synchronously reads the saved offline manifest for [courseId] if available.
  OfflineVaultCourseManifest? getCourseManifestSync(String courseId) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    if (userId.isEmpty || cId.isEmpty) return null;
    final box = storageService.getUserBox(StorageKeys.offlineVaultIndexBox);
    if (box == null || !box.isOpen) return null;
    return OfflineVaultCourseManifest.decodeEnvelope(box.get(cId));
  }

  @override
  Future<bool> hasItem({
    required String courseId,
    required String itemId,
  }) async {
    final userId = storageService.activeUserId;
    final manifest = getCourseManifestSync(courseId);
    final record = manifest?.itemsById[itemId.trim()];
    if (userId.isEmpty || record == null) return false;
    final file = await _vaultFile(
      userId: userId,
      courseId: courseId,
      scope: record.scope,
      itemId: record.itemId,
    );
    return file.exists();
  }

  @override
  Future<Uint8List?> readDecryptedBytes({
    required String courseId,
    required String itemId,
  }) async {
    final resolved = await _resolveItemAndKey(courseId, itemId);
    if (resolved == null) return null;
    try {
      return await cipher.decryptToBytes(
        sourceFile: resolved.file,
        keyBytes: resolved.keyBytes,
        aadContext: resolved.aad,
      );
    } on GbencCorruptException {
      await deleteVaultItems(courseId: courseId, itemIds: <String>[itemId]);
      return null;
    }
  }

  @override
  Future<File?> decryptToFile({
    required String courseId,
    required String itemId,
    required File destinationFile,
    void Function(int processed, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final resolved = await _resolveItemAndKey(courseId, itemId);
    if (resolved == null) return null;
    try {
      await cipher.decryptToFile(
        sourceFile: resolved.file,
        destinationFile: destinationFile,
        keyBytes: resolved.keyBytes,
        aadContext: resolved.aad,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
      return destinationFile;
    } on GbencCorruptException {
      await _safeDelete(destinationFile);
      await deleteVaultItems(courseId: courseId, itemIds: <String>[itemId]);
      return null;
    }
  }

  /// Downloads [endpointPath] to a temp `.dl.part`, validates magic bytes,
  /// chunk-encrypts to `.gbenc.part`, atomically promotes to `.gbenc`, and
  /// immediately updates `offline_vault_index_box`.
  Future<OfflineVaultItemRecord> downloadAndEncryptItem({
    required String courseId,
    required String scope,
    required String itemId,
    required String endpointPath,
    required String fileName,
    required String fileExtension,
    int? expectedSizeBytes,
    void Function(int received, int total)? onDownloadProgress,
    CancelToken? cancelToken,
  }) async {
    final capturedUserId = storageService.activeUserId;
    if (capturedUserId.isEmpty) {
      throw const CacheException('No active authenticated session.');
    }

    final cId = courseId.trim();
    final iId = itemId.trim();
    final cleanScope = scope.trim();
    final finalFile = await _vaultFile(
      userId: capturedUserId,
      courseId: cId,
      scope: cleanScope,
      itemId: iId,
    );
    await finalFile.parent.create(recursive: true);

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final dlPart = File('${finalFile.path}.$stamp.dl.part');
    final encPart = File('${finalFile.path}.$stamp.gbenc.part');

    try {
      final response = await apiClient.dio.download(
        endpointPath,
        dlPart.path,
        options: Options(
          receiveTimeout: MediaLimits.multipartRequestReceiveTimeout,
          headers: const <String, dynamic>{'Accept': '*/*'},
        ),
        deleteOnError: true,
        cancelToken: cancelToken,
        onReceiveProgress: onDownloadProgress,
      );

      _assertSameSession(capturedUserId);
      final dlLength = await dlPart.length();
      if (dlLength <= 0) {
        throw const ServerException('Downloaded offline file is empty.');
      }

      await OfflineVaultDownloadHelper.validateDownloadedFile(
        dlPart,
        fileName: fileName,
        contentType: response.headers.value('content-type'),
      );

      final keyBytes = await OfflineVaultDownloadHelper.getOrCreateUserKey(
        secureStorage,
        capturedUserId,
      );
      await cipher.encryptFile(
        sourceFile: dlPart,
        destinationFile: encPart,
        keyBytes: keyBytes,
        aadContext: _buildAad(
          userId: capturedUserId,
          courseId: cId,
          scope: cleanScope,
          itemId: iId,
        ),
        cancelToken: cancelToken,
      );

      _assertSameSession(capturedUserId);
      await _safeDelete(dlPart);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      final promoted = await encPart.rename(finalFile.path);
      final encryptedBytes = await promoted.length();

      final record = OfflineVaultItemRecord(
        itemId: iId,
        scope: cleanScope,
        fileName: fileName.trim(),
        fileExtension: fileExtension.trim().toLowerCase(),
        originalSizeBytes: dlLength,
        encryptedSizeBytes: encryptedBytes,
        endpointPath: endpointPath,
        savedAt: DateTime.now().toUtc(),
      );
      await _upsertRecord(cId, cleanScope, record);
      return record;
    } on DioException catch (e) {
      await _safeDelete(dlPart);
      await _safeDelete(encPart);
      if (e.type == DioExceptionType.cancel ||
          cancelToken?.isCancelled == true) {
        rethrow;
      }
      await OfflineVaultDownloadHelper.rethrowMappedDioError(
        error: e,
        courseId: cId,
        securityPurger: securityPurger,
      );
    } catch (_) {
      await _safeDelete(dlPart);
      await _safeDelete(encPart);
      rethrow;
    }
  }

  /// Marks [tabs] as saved for [courseId] in `offline_vault_index_box`.
  Future<void> markTabsSaved({
    required String courseId,
    required Set<String> tabs,
    Map<String, int>? metadataCounts,
  }) async {
    final cId = courseId.trim();
    if (cId.isEmpty || (tabs.isEmpty && (metadataCounts?.isEmpty ?? true))) {
      return;
    }
    await _manifestLock.synchronized(() async {
      final box = storageService.getUserBox(StorageKeys.offlineVaultIndexBox);
      if (box == null || !box.isOpen) return;
      final existing = getCourseManifestSync(cId);
      final nextTabs = <String>{...?existing?.savedTabs, ...tabs};
      final nextMeta = Map<String, int>.of(
        existing?.metadataCounts ?? const {},
      );
      if (metadataCounts != null) {
        for (final entry in metadataCounts.entries) {
          final key = entry.key.trim();
          if (key.isNotEmpty && entry.value >= 0) {
            nextMeta[key] = entry.value;
          }
        }
      }
      final next = OfflineVaultCourseManifest(
        courseId: cId,
        updatedAt: DateTime.now().toUtc(),
        savedTabs: Set<String>.unmodifiable(nextTabs),
        itemsById: existing?.itemsById ?? const {},
        metadataCounts: Map<String, int>.unmodifiable(nextMeta),
      );
      await box.put(cId, next.encodeEnvelope());
    });
    _emitChange(cId);
  }

  Future<void> deleteVaultScope({
    required String courseId,
    required String scope,
  }) async {
    final cId = courseId.trim();
    final cleanScope = scope.trim();
    final userId = storageService.activeUserId;
    if (cId.isEmpty || cleanScope.isEmpty || userId.isEmpty) return;

    await _manifestLock.synchronized(() async {
      await securityPurger.purgeVaultScope(
        courseId: cId,
        scopeSegment: cleanScope,
        userIdOverride: userId,
      );
    });
    _emitChange(cId);
  }

  Future<void> deleteVaultItems({
    required String courseId,
    required Iterable<String> itemIds,
  }) async {
    final cId = courseId.trim();
    final cleanIds = itemIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (cId.isEmpty || cleanIds.isEmpty) return;

    await _manifestLock.synchronized(() async {
      await securityPurger.purgeVaultItems(courseId: cId, itemIds: cleanIds);
    });
    _emitChange(cId);
  }

  Future<void> deleteCourseVault({required String courseId}) async {
    final cId = courseId.trim();
    if (cId.isEmpty) return;
    await _manifestLock.synchronized(() async {
      await securityPurger.purgeCourseVault(cId);
    });
    _emitChange(cId);
  }

  Future<int> getTotalVaultUsageBytes({String? userIdOverride}) async {
    final userId = userIdOverride ?? storageService.activeUserId;
    final sanitized = StorageService.sanitizeUserId(userId);
    if (sanitized.isEmpty) return 0;
    try {
      final root = await _supportDirectoryProvider();
      final sep = Platform.pathSeparator;
      final dir = Directory('${root.path}${sep}greyboard_vault$sep$sanitized');
      if (!await dir.exists()) return 0;
      var total = 0;
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) total += await entity.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<({File file, Uint8List keyBytes, GbencAadContext aad})?>
  _resolveItemAndKey(String courseId, String itemId) async {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final iId = itemId.trim();
    if (userId.isEmpty || cId.isEmpty || iId.isEmpty) return null;

    final manifest = getCourseManifestSync(cId);
    final record = manifest?.itemsById[iId];
    if (record == null) return null;

    final file = await _vaultFile(
      userId: userId,
      courseId: cId,
      scope: record.scope,
      itemId: iId,
    );
    if (!await file.exists()) return null;

    final keyBytes = await OfflineVaultDownloadHelper.readExistingUserKey(
      secureStorage,
      userId,
    );
    if (keyBytes == null) return null;

    return (
      file: file,
      keyBytes: keyBytes,
      aad: _buildAad(
        userId: userId,
        courseId: cId,
        scope: record.scope,
        itemId: iId,
      ),
    );
  }

  Future<void> _upsertRecord(
    String courseId,
    String scope,
    OfflineVaultItemRecord record,
  ) async {
    await _manifestLock.synchronized(() async {
      final box = storageService.getUserBox(StorageKeys.offlineVaultIndexBox);
      if (box == null || !box.isOpen) return;
      final existing = getCourseManifestSync(courseId);
      final nextItems = Map<String, OfflineVaultItemRecord>.of(
        existing?.itemsById ?? const {},
      )..[record.itemId] = record;
      final nextTabs = <String>{...?existing?.savedTabs, scope};
      final next = OfflineVaultCourseManifest(
        courseId: courseId,
        updatedAt: DateTime.now().toUtc(),
        savedTabs: Set<String>.unmodifiable(nextTabs),
        itemsById: Map<String, OfflineVaultItemRecord>.unmodifiable(nextItems),
        metadataCounts: existing?.metadataCounts ?? const <String, int>{},
      );
      await box.put(courseId, next.encodeEnvelope());
    });
    _emitChange(courseId);
  }

  GbencAadContext _buildAad({
    required String userId,
    required String courseId,
    required String scope,
    required String itemId,
  }) => GbencAadContext(
    userId: StorageService.sanitizeUserId(userId),
    courseId: CourseCacheSecurityPurger.sanitizeCourseId(courseId),
    scope: scope.trim(),
    itemId: CourseCacheSecurityPurger.sanitizeCourseId(itemId),
  );

  Future<File> _vaultFile({
    required String userId,
    required String courseId,
    required String scope,
    required String itemId,
  }) async {
    final root = await _supportDirectoryProvider();
    final sep = Platform.pathSeparator;
    final sUser = StorageService.sanitizeUserId(userId);
    final sCourse = CourseCacheSecurityPurger.sanitizeCourseId(courseId);
    final sItem = CourseCacheSecurityPurger.sanitizeCourseId(itemId);
    return File(
      '${root.path}$sep'
      'greyboard_vault$sep$sUser$sep$sCourse$sep$scope$sep$sItem.gbenc',
    );
  }

  void _assertSameSession(String capturedUserId) {
    if (storageService.activeUserId != capturedUserId ||
        capturedUserId.isEmpty) {
      throw const CacheException('Session changed mid-flight.');
    }
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _coursePurgedSub?.cancel();
    await _contentPurgedSub?.cancel();
    await _announcementsPurgedSub?.cancel();
    await _classworkPurgedSub?.cancel();
    await _materialsEvictedSub?.cancel();
    await _vaultChangedController.close();
  }
}
