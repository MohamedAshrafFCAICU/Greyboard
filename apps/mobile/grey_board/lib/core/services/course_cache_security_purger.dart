import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../constants/storage_keys.dart';
import 'storage_service.dart';

/// Tier-3 Offline Course Security Lock enforcer.
///
/// Diffs cached course records against authoritative server enrollment lists
/// and purges stale/revoked/unenrolled course entries from encrypted Hive boxes
/// (`courses_box`, `archived_courses_box`, `course_details_box`, `announcements_box`,
/// `course_content_box`) as well as app-private temporary preview directories
/// (`greyboard_previews/<userId>/<courseId>/`) and encrypted vault directories
/// (`greyboard_vault/<userId>/<courseId>/`).
class CourseCacheSecurityPurger {
  final StorageService storageService;
  final Future<Directory> Function() _tempDirectoryProvider;
  final Future<Directory> Function() _supportDirectoryProvider;

  final StreamController<String> _announcementsPurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _contentPurgedController =
      StreamController<String>.broadcast();
  final StreamController<({String courseId, List<String> materialIds})>
  _materialsEvictedController =
      StreamController<
        ({String courseId, List<String> materialIds})
      >.broadcast();
  final StreamController<String> _coursePurgedController =
      StreamController<String>.broadcast();

  CourseCacheSecurityPurger({
    required this.storageService,
    Future<Directory> Function()? tempDirectoryProvider,
    Future<Directory> Function()? supportDirectoryProvider,
  }) : _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory;

  /// Emits `courseId` whenever cached announcements for a course are evicted
  /// (either via selective delete or full course purge).
  Stream<String> get announcementsPurgedEvents =>
      _announcementsPurgedController.stream;

  /// Emits `courseId` whenever cached course content modules/materials are
  /// evicted (e.g. `DELETE /api/course/{id}?deleteContent=true` or full purge).
  Stream<String> get contentPurgedEvents => _contentPurgedController.stream;

  /// Emits evicted `(courseId, materialIds)` whenever specific materials or
  /// modules are deleted or course content is purged so in-memory caches evict.
  Stream<({String courseId, List<String> materialIds})>
  get materialsEvictedEvents => _materialsEvictedController.stream;

  /// Emits `courseId` whenever a course is fully purged (e.g. `403`/`404` or unenroll).
  Stream<String> get coursePurgedEvents => _coursePurgedController.stream;

  static String sanitizeCourseId(String? courseId) {
    if (courseId == null || courseId.trim().isEmpty) return '';
    return courseId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  /// Diffs all non-meta keys in [boxBaseName] against [authoritativeCourseIds]
  /// and purges every removed course from Hive and disk directories.
  ///
  /// Returns the list of purged course IDs.
  Future<List<String>> purgeRemovedCourses({
    required String boxBaseName,
    required Iterable<String> authoritativeCourseIds,
    String? userIdOverride,
  }) async {
    final userId = userIdOverride ?? storageService.activeUserId;
    final box = storageService.getUserBox(boxBaseName);
    if (box == null || !box.isOpen) {
      return const <String>[];
    }

    final validIds = authoritativeCourseIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    final keysToRemove = <dynamic>[];
    final purgedIds = <String>[];

    for (final rawKey in box.keys) {
      final keyStr = rawKey.toString();
      if (keyStr.startsWith(StorageKeys.metaPrefix)) {
        continue;
      }
      if (!validIds.contains(keyStr)) {
        keysToRemove.add(rawKey);
        purgedIds.add(keyStr);
      }
    }

    if (keysToRemove.isNotEmpty) {
      await box.deleteAll(keysToRemove);
    }

    for (final courseId in purgedIds) {
      final siblingBoxName = boxBaseName == StorageKeys.coursesBox
          ? StorageKeys.archivedCoursesBox
          : (boxBaseName == StorageKeys.archivedCoursesBox
                ? StorageKeys.coursesBox
                : null);
      final siblingBox = siblingBoxName != null
          ? storageService.getUserBox(siblingBoxName)
          : null;
      final existsInSibling =
          siblingBox != null &&
          siblingBox.isOpen &&
          siblingBox.containsKey(courseId);
      if (!existsInSibling) {
        await _deleteKeyFromBox(StorageKeys.courseDetailsBox, courseId);
        await purgeCourseAnnouncements(courseId);
        await purgeCourseContent(courseId);
        await _deleteCourseDirectories(userId: userId, courseId: courseId);
        if (!_coursePurgedController.isClosed) {
          _coursePurgedController.add(courseId);
        }
      }
    }

    return List<String>.unmodifiable(purgedIds);
  }

  /// Immediately purges a single [courseId] from `courses_box`,
  /// `archived_courses_box`, `course_details_box`, `announcements_box`, plus
  /// its preview & vault directories (e.g. on `403`/`404`).
  Future<void> purgeCourse(String courseId, {String? userIdOverride}) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;

    final userId = userIdOverride ?? storageService.activeUserId;
    await _deleteKeyFromBox(StorageKeys.coursesBox, trimmed);
    await _deleteKeyFromBox(StorageKeys.archivedCoursesBox, trimmed);
    await _deleteKeyFromBox(StorageKeys.courseDetailsBox, trimmed);
    await purgeCourseAnnouncements(trimmed);
    await purgeCourseContent(trimmed);
    await _deleteCourseDirectories(userId: userId, courseId: trimmed);
    if (!_coursePurgedController.isClosed) {
      _coursePurgedController.add(trimmed);
    }
  }

  /// Evicts cached course content modules & materials for [courseId] from
  /// `course_content_box`, removes saved PDF reader positions for those
  /// materials from `pdf_reader_state_box`, and broadcasts eviction events.
  Future<void> purgeCourseContent(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    final materialIds = _extractContentMaterialIds(trimmed);
    await _deleteKeyFromBox(StorageKeys.courseContentBox, trimmed);
    await purgeMaterials(trimmed, materialIds);
    if (!_contentPurgedController.isClosed) {
      _contentPurgedController.add(trimmed);
    }
  }

  /// Evicts saved PDF reader positions and broadcasts RAM-cache eviction for
  /// specific deleted [materialIds] inside [courseId].
  Future<void> purgeMaterials(
    String courseId,
    Iterable<String> materialIds,
  ) async {
    final cId = courseId.trim();
    if (cId.isEmpty) return;
    final cleanIds = materialIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (cleanIds.isEmpty) return;

    final pdfBox = storageService.getUserBox(StorageKeys.pdfReaderStateBox);
    if (pdfBox != null && pdfBox.isOpen) {
      final keysToDelete = <dynamic>[];
      for (final id in cleanIds) {
        final compositeKey = '$cId::$id';
        if (pdfBox.containsKey(compositeKey)) {
          keysToDelete.add(compositeKey);
        }
      }
      if (keysToDelete.isNotEmpty) {
        await pdfBox.deleteAll(keysToDelete);
      }
    }

    if (!_materialsEvictedController.isClosed) {
      _materialsEvictedController.add((courseId: cId, materialIds: cleanIds));
    }
  }

  List<String> _extractContentMaterialIds(String courseId) {
    final box = storageService.getUserBox(StorageKeys.courseContentBox);
    if (box == null || !box.isOpen) return const <String>[];
    final raw = box.get(courseId);
    if (raw == null || raw.trim().isEmpty) return const <String>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <String>[];
      final modules = decoded['items'];
      if (modules is! List) return const <String>[];
      final ids = <String>[];
      for (final mod in modules) {
        if (mod is! Map) continue;
        final materials = mod['materials'];
        if (materials is! List) continue;
        for (final mat in materials) {
          if (mat is! Map) continue;
          final id = mat['id']?.toString().trim() ?? '';
          if (id.isNotEmpty) ids.add(id);
        }
      }
      return ids;
    } catch (_) {
      return const <String>[];
    }
  }

  /// Evicts cached announcements, comments, and saved PDF reader positions for
  /// [courseId] from `announcements_box`, `announcement_comments_box`, and
  /// `pdf_reader_state_box`
  /// (e.g. when Creator executes `DELETE /api/course/{id}?deleteAnnouncements=true`).
  Future<void> purgeCourseAnnouncements(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.announcementsBox, trimmed);
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.announcementCommentsBox,
      '$trimmed::',
    );
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.pdfReaderStateBox,
      '$trimmed::',
    );
    if (!_announcementsPurgedController.isClosed) {
      _announcementsPurgedController.add(trimmed);
    }
  }

  /// Evicts cached comments for a single deleted announcement.
  Future<void> purgeAnnouncementComments(
    String courseId,
    String announcementId,
  ) async {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    if (cId.isEmpty || aId.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.announcementCommentsBox, '$cId::$aId');
  }

  Future<void> _deleteKeyFromBox(String boxBaseName, String courseId) async {
    final box = storageService.getUserBox(boxBaseName);
    if (box == null || !box.isOpen) return;
    final keysToDelete = <dynamic>[];
    for (final rawKey in box.keys) {
      if (rawKey.toString() == courseId) {
        keysToDelete.add(rawKey);
      }
    }
    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }

  Future<void> _deleteKeysWithPrefixFromBox(
    String boxBaseName,
    String prefix,
  ) async {
    final box = storageService.getUserBox(boxBaseName);
    if (box == null || !box.isOpen) return;
    final courseIdOnly = prefix.endsWith('::')
        ? prefix.substring(0, prefix.length - 2)
        : prefix;
    final keysToDelete = <dynamic>[];
    for (final rawKey in box.keys) {
      final keyStr = rawKey.toString();
      if (keyStr.startsWith(prefix) || keyStr == courseIdOnly) {
        keysToDelete.add(rawKey);
      }
    }
    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }

  Future<void> _deleteCourseDirectories({
    required String userId,
    required String courseId,
  }) async {
    final sanitizedUser = StorageService.sanitizeUserId(userId);
    final sanitizedCourse = sanitizeCourseId(courseId);
    if (sanitizedUser.isEmpty || sanitizedCourse.isEmpty) return;

    await _deleteSubDir(
      provider: _tempDirectoryProvider,
      folderName: 'greyboard_previews',
      sanitizedUser: sanitizedUser,
      sanitizedCourse: sanitizedCourse,
    );
    await _deleteSubDir(
      provider: _supportDirectoryProvider,
      folderName: 'greyboard_vault',
      sanitizedUser: sanitizedUser,
      sanitizedCourse: sanitizedCourse,
    );
  }

  Future<void> _deleteSubDir({
    required Future<Directory> Function() provider,
    required String folderName,
    required String sanitizedUser,
    required String sanitizedCourse,
  }) async {
    try {
      final root = await provider();
      final sep = Platform.pathSeparator;
      final dir = Directory(
        '${root.path}$sep$folderName$sep$sanitizedUser$sep$sanitizedCourse',
      );
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {
      // Safe no-op in tests without path_provider or if directory is absent.
    }
  }
}
