import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../constants/storage_keys.dart';
import 'offline_vault_manifest.dart';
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
  final StreamController<String> _peoplePurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _attendancePurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _calendarPurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _classworkPurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _gradesPurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _liveSessionsPurgedController =
      StreamController<String>.broadcast();
  final StreamController<String> _calendarInvalidatedController =
      StreamController<String>.broadcast();
  final StreamController<String> _gradesInvalidatedController =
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

  /// Emits `courseId` whenever cached course people & waitlist entries are
  /// evicted (e.g. `DELETE /api/course/{id}?deletePeople=true` or full purge).
  Stream<String> get peoplePurgedEvents => _peoplePurgedController.stream;

  /// Emits `courseId` whenever cached course attendance history is evicted
  /// (e.g. `DELETE /api/course/{id}?deleteAttendance=true` or full purge).
  Stream<String> get attendancePurgedEvents =>
      _attendancePurgedController.stream;

  /// Emits `courseId` whenever cached course calendar events are evicted
  /// (e.g. `DELETE /api/course/{id}?deleteCalendar=true` or full purge).
  Stream<String> get calendarPurgedEvents => _calendarPurgedController.stream;

  /// Emits `courseId` whenever cached course classwork (assignments) are evicted
  /// (e.g. `DELETE /api/course/{id}?deleteClasswork=true` or full purge).
  Stream<String> get classworkPurgedEvents => _classworkPurgedController.stream;

  /// Emits `courseId` whenever cached course grades are evicted
  /// (e.g. `DELETE /api/course/{id}?deleteGrades=true` or full purge).
  Stream<String> get gradesPurgedEvents => _gradesPurgedController.stream;

  /// Emits `courseId` whenever cached course live sessions are evicted.
  Stream<String> get liveSessionsPurgedEvents =>
      _liveSessionsPurgedController.stream;

  /// Emits `courseId` whenever assignment mutations or selective classwork
  /// deletions invalidate linked `AutoAssignment` calendar events on the server.
  Stream<String> get calendarInvalidatedEvents =>
      _calendarInvalidatedController.stream;

  /// Emits `courseId` whenever grading/publishing/deletion mutations in
  /// Classwork, Attendance, or People invalidate cached Gradebook hydration lazily.
  Stream<String> get gradesInvalidatedEvents =>
      _gradesInvalidatedController.stream;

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
        await purgeCoursePeople(courseId);
        await purgeCourseAttendance(courseId);
        await purgeCourseCalendar(courseId);
        await purgeCourseClasswork(courseId);
        await purgeCourseGrades(courseId);
        await purgeCourseLiveSessions(courseId);
        await _deleteKeysWithPrefixFromBox(
          StorageKeys.mediaPlayerStateBox,
          '$courseId::',
        );
        await _deleteKeyFromBox(StorageKeys.offlineVaultIndexBox, courseId);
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
    await purgeCoursePeople(trimmed);
    await purgeCourseAttendance(trimmed);
    await purgeCourseCalendar(trimmed);
    await purgeCourseClasswork(trimmed);
    await purgeCourseGrades(trimmed);
    await purgeCourseLiveSessions(trimmed);
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.mediaPlayerStateBox,
      '$trimmed::',
    );
    await _deleteKeyFromBox(StorageKeys.offlineVaultIndexBox, trimmed);
    await _deleteCourseDirectories(userId: userId, courseId: trimmed);
    if (!_coursePurgedController.isClosed) {
      _coursePurgedController.add(trimmed);
    }
  }

  /// Evicts cached course content modules & materials for [courseId] from
  /// `course_content_box`, removes saved PDF/media positions for content
  /// materials, deletes `greyboard_previews/<user>/<course>/content/`,
  /// and broadcasts eviction events without touching announcement media.
  Future<void> purgeCourseContent(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    final materialIds = _extractContentMaterialIds(trimmed);
    await _deleteKeyFromBox(StorageKeys.courseContentBox, trimmed);
    await purgeMaterials(trimmed, materialIds);
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.mediaPlayerStateBox,
      '$trimmed::content::',
    );
    await _deletePreviewScopeDir(
      userId: storageService.activeUserId,
      courseId: trimmed,
      scopeSegment: 'content',
    );
    await purgeVaultScope(courseId: trimmed, scopeSegment: 'content');
    if (!_contentPurgedController.isClosed) {
      _contentPurgedController.add(trimmed);
    }
  }

  /// Evicts cached course roster & waitlist entries for [courseId] from
  /// `course_people_box` and broadcasts eviction without touching other tabs.
  Future<void> purgeCoursePeople(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.coursePeopleBox, trimmed);
    if (!_peoplePurgedController.isClosed) {
      _peoplePurgedController.add(trimmed);
    }
  }

  /// Evicts cached course attendance history for [courseId] from
  /// `course_attendance_box` and broadcasts eviction without touching other tabs.
  Future<void> purgeCourseAttendance(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.courseAttendanceBox, trimmed);
    if (!_attendancePurgedController.isClosed) {
      _attendancePurgedController.add(trimmed);
    }
  }

  /// Evicts cached course calendar events for [courseId] from
  /// `course_calendar_box` and broadcasts eviction without touching other tabs.
  Future<void> purgeCourseCalendar(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.courseCalendarBox, trimmed);
    if (!_calendarPurgedController.isClosed) {
      _calendarPurgedController.add(trimmed);
    }
  }

  /// Signals that server-side `AutoAssignment` calendar events for [courseId]
  /// changed so Course & Global Calendar caches clear Rule 10 hydration lazily.
  void notifyCourseCalendarInvalidated(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    if (!_calendarInvalidatedController.isClosed) {
      _calendarInvalidatedController.add(trimmed);
    }
  }

  /// Evicts cached course gradebook entries for [courseId] from
  /// `course_grades_box` and broadcasts eviction without touching other tabs.
  Future<void> purgeCourseGrades(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.courseGradesBox, trimmed);
    await storageService.setBoxHydrated('grades_instructor_$trimmed', false);
    await storageService.setBoxHydrated('grades_student_$trimmed', false);
    if (!_gradesPurgedController.isClosed) {
      _gradesPurgedController.add(trimmed);
    }
  }

  /// Evicts cached live session metadata for [courseId] from
  /// `live_sessions_box` and clears its Rule 10 hydration flag.
  Future<void> purgeCourseLiveSessions(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.liveSessionsBox, trimmed);
    await storageService.setBoxHydrated('live_sessions_$trimmed', false);
    if (!_liveSessionsPurgedController.isClosed) {
      _liveSessionsPurgedController.add(trimmed);
    }
  }

  /// Signals that grading/publishing/deletion mutations in Classwork,
  /// Attendance, or People changed server gradebook data so
  /// `CourseGradesRepositoryImpl` clears Rule 10 hydration lazily.
  void notifyCourseGradesInvalidated(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    if (!_gradesInvalidatedController.isClosed) {
      _gradesInvalidatedController.add(trimmed);
    }
  }

  /// Evicts cached course classwork (`assignments_box`, `quizzes_box`),
  /// classwork media previews (`greyboard_previews/<user>/<course>/classwork/`),
  /// `.gbenc` classwork vault entries (`greyboard_vault/<user>/<course>/classwork/`),
  /// saved classwork media playback positions, and assignment attachment PDF states.
  Future<void> purgeCourseClasswork(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    final attachmentIds = _extractClassworkAttachmentIds(trimmed);
    await _deleteKeyFromBox(StorageKeys.assignmentsBox, trimmed);
    await _deleteKeyFromBox(StorageKeys.quizzesBox, trimmed);
    if (attachmentIds.isNotEmpty) {
      final pdfBox = storageService.getUserBox(StorageKeys.pdfReaderStateBox);
      if (pdfBox != null && pdfBox.isOpen) {
        final keys = <dynamic>[
          for (final id in attachmentIds)
            if (pdfBox.containsKey('$trimmed::$id')) '$trimmed::$id',
        ];
        if (keys.isNotEmpty) {
          await pdfBox.deleteAll(keys);
        }
      }
      if (!_materialsEvictedController.isClosed) {
        _materialsEvictedController.add((
          courseId: trimmed,
          materialIds: attachmentIds,
        ));
      }
    }
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.mediaPlayerStateBox,
      '$trimmed::classwork::',
    );
    await _deletePreviewScopeDir(
      userId: storageService.activeUserId,
      courseId: trimmed,
      scopeSegment: 'classwork',
    );
    await purgeVaultScope(courseId: trimmed, scopeSegment: 'classwork');
    if (!_classworkPurgedController.isClosed) {
      _classworkPurgedController.add(trimmed);
    }
  }

  List<String> _extractClassworkAttachmentIds(String courseId) {
    final box = storageService.getUserBox(StorageKeys.assignmentsBox);
    if (box == null || !box.isOpen) return const <String>[];
    final raw = box.get(courseId);
    if (raw == null || raw.trim().isEmpty) return const <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <String>[];
      final assignments = decoded['items'];
      if (assignments is! List) return const <String>[];
      final ids = <String>[];
      for (final item in assignments) {
        if (item is! Map) continue;
        final attachments = item['attachments'];
        if (attachments is! List) continue;
        for (final att in attachments) {
          if (att is! Map) continue;
          final id = att['id']?.toString().trim() ?? '';
          if (id.isNotEmpty) ids.add(id);
        }
      }
      return ids;
    } catch (_) {
      return const <String>[];
    }
  }

  /// Evicts saved PDF/media reader positions, matching content preview files,
  /// and broadcasts RAM/disk-cache eviction for deleted [materialIds] in [courseId].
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

    final mediaBox = storageService.getUserBox(StorageKeys.mediaPlayerStateBox);
    if (mediaBox != null && mediaBox.isOpen) {
      final keysToDelete = <dynamic>[];
      for (final id in cleanIds) {
        final compositeKey = '$cId::content::$id';
        if (mediaBox.containsKey(compositeKey)) {
          keysToDelete.add(compositeKey);
        }
      }
      if (keysToDelete.isNotEmpty) {
        await mediaBox.deleteAll(keysToDelete);
      }
    }

    await _deleteMatchingScopePreviewFiles(
      userId: storageService.activeUserId,
      courseId: cId,
      scopeSegment: 'content',
      itemIds: cleanIds,
    );
    await purgeVaultItems(courseId: cId, itemIds: cleanIds);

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

  /// Evicts cached announcements, comments, announcement preview media, and
  /// saved reader/player positions for [courseId] without touching content media.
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
    await _deleteKeysWithPrefixFromBox(
      StorageKeys.mediaPlayerStateBox,
      '$trimmed::announcements::',
    );
    await _deletePreviewScopeDir(
      userId: storageService.activeUserId,
      courseId: trimmed,
      scopeSegment: 'announcements',
    );
    await purgeVaultScope(courseId: trimmed, scopeSegment: 'announcements');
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

  Future<void> _deletePreviewScopeDir({
    required String userId,
    required String courseId,
    required String scopeSegment,
  }) async {
    final sanitizedUser = StorageService.sanitizeUserId(userId);
    final sanitizedCourse = sanitizeCourseId(courseId);
    if (sanitizedUser.isEmpty || sanitizedCourse.isEmpty) return;
    try {
      final root = await _tempDirectoryProvider();
      final sep = Platform.pathSeparator;
      final dir = Directory(
        '${root.path}$sep'
        'greyboard_previews$sep$sanitizedUser$sep$sanitizedCourse$sep$scopeSegment',
      );
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _deleteMatchingScopePreviewFiles({
    required String userId,
    required String courseId,
    required String scopeSegment,
    required List<String> itemIds,
  }) async {
    final sanitizedUser = StorageService.sanitizeUserId(userId);
    final sanitizedCourse = sanitizeCourseId(courseId);
    if (sanitizedUser.isEmpty || sanitizedCourse.isEmpty || itemIds.isEmpty) {
      return;
    }
    try {
      final root = await _tempDirectoryProvider();
      final sep = Platform.pathSeparator;
      final scopeDir = Directory(
        '${root.path}$sep'
        'greyboard_previews$sep$sanitizedUser$sep$sanitizedCourse$sep$scopeSegment',
      );
      if (!await scopeDir.exists()) return;
      final sanitizedIds = itemIds.map(sanitizeCourseId).toSet();
      await for (final entity in scopeDir.list(followLinks: false)) {
        if (entity is! File) continue;
        final leaf = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : '';
        final stem = leaf.contains('.') ? leaf.split('.').first : leaf;
        if (sanitizedIds.contains(stem)) {
          await entity.delete();
        }
      }
    } catch (_) {}
  }

  /// Removes all encrypted `.gbenc` files for [courseId] under
  /// `greyboard_vault/<userId>/<courseId>/<scopeSegment>/` and prunes matching
  /// entries from `offline_vault_index_box`.
  Future<void> purgeVaultScope({
    required String courseId,
    required String scopeSegment,
    String? userIdOverride,
  }) async {
    final cId = courseId.trim();
    final scope = scopeSegment.trim();
    final userId = userIdOverride ?? storageService.activeUserId;
    if (cId.isEmpty || scope.isEmpty || userId.isEmpty) return;

    await _deleteSubDir(
      provider: _supportDirectoryProvider,
      folderName: 'greyboard_vault',
      sanitizedUser: StorageService.sanitizeUserId(userId),
      sanitizedCourse:
          '${sanitizeCourseId(cId)}${Platform.pathSeparator}$scope',
    );
    await _pruneVaultManifest(courseId: cId, removeScope: scope);
  }

  /// Removes specific [itemIds] from `greyboard_vault/<userId>/<courseId>/`
  /// and `offline_vault_index_box` without touching sibling items or tabs.
  Future<void> purgeVaultItems({
    required String courseId,
    required Iterable<String> itemIds,
    String? userIdOverride,
  }) async {
    final cId = courseId.trim();
    final userId = userIdOverride ?? storageService.activeUserId;
    final cleanIds = itemIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (cId.isEmpty || userId.isEmpty || cleanIds.isEmpty) return;

    final sUser = StorageService.sanitizeUserId(userId);
    final sCourse = sanitizeCourseId(cId);
    if (sUser.isNotEmpty && sCourse.isNotEmpty) {
      try {
        final root = await _supportDirectoryProvider();
        final sep = Platform.pathSeparator;
        final courseDir = Directory(
          '${root.path}${sep}greyboard_vault$sep$sUser$sep$sCourse',
        );
        if (await courseDir.exists()) {
          final sIds = cleanIds.map(sanitizeCourseId).toSet();
          await for (final entity in courseDir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is! File) continue;
            final leaf = entity.uri.pathSegments.isNotEmpty
                ? entity.uri.pathSegments.last
                : '';
            final stem = leaf.contains('.') ? leaf.split('.').first : leaf;
            if (sIds.contains(stem)) {
              await entity.delete();
            }
          }
        }
      } catch (_) {}
    }

    await _pruneVaultManifest(courseId: cId, removeItemIds: cleanIds);
  }

  /// Removes the entire `.gbenc` vault directory and `offline_vault_index_box`
  /// entry for [courseId] without clearing online course/announcement/content
  /// SWR caches.
  Future<void> purgeCourseVault(
    String courseId, {
    String? userIdOverride,
  }) async {
    final cId = courseId.trim();
    final userId = userIdOverride ?? storageService.activeUserId;
    if (cId.isEmpty) return;
    await _deleteKeyFromBox(StorageKeys.offlineVaultIndexBox, cId);
    final sUser = StorageService.sanitizeUserId(userId);
    final sCourse = sanitizeCourseId(cId);
    if (sUser.isNotEmpty && sCourse.isNotEmpty) {
      await _deleteSubDir(
        provider: _supportDirectoryProvider,
        folderName: 'greyboard_vault',
        sanitizedUser: sUser,
        sanitizedCourse: sCourse,
      );
    }
  }

  Future<void> _pruneVaultManifest({
    required String courseId,
    String? removeScope,
    Set<String> removeItemIds = const <String>{},
  }) async {
    final box = storageService.getUserBox(StorageKeys.offlineVaultIndexBox);
    if (box == null || !box.isOpen) return;
    final manifest = OfflineVaultCourseManifest.decodeEnvelope(
      box.get(courseId),
    );
    if (manifest == null) return;

    final nextTabs = Set<String>.of(manifest.savedTabs);
    final nextMetadata = Map<String, int>.of(manifest.metadataCounts);
    if (removeScope != null) {
      nextTabs.remove(removeScope);
      nextMetadata.remove(removeScope);
    }
    final nextItems = <String, OfflineVaultItemRecord>{};
    for (final entry in manifest.itemsById.entries) {
      if (removeScope != null && entry.value.scope == removeScope) continue;
      if (removeItemIds.contains(entry.key)) continue;
      nextItems[entry.key] = entry.value;
    }

    if (nextTabs.isEmpty && nextItems.isEmpty && nextMetadata.isEmpty) {
      await box.delete(courseId);
    } else {
      final updated = manifest.copyWith(
        updatedAt: DateTime.now().toUtc(),
        savedTabs: Set<String>.unmodifiable(nextTabs),
        itemsById: Map<String, OfflineVaultItemRecord>.unmodifiable(nextItems),
        metadataCounts: Map<String, int>.unmodifiable(nextMetadata),
      );
      await box.put(courseId, updated.encodeEnvelope());
    }
  }
}
