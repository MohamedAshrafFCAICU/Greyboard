import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/offline_vault_manifest.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:hive_ce/hive.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_purger_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_purger_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_purger_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.announcementCommentsBox);
    storage.registerUserBox(StorageKeys.pdfReaderStateBox);
    await storage.initEncryption(
      _InMemorySecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_99');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
  });

  tearDown(() async {
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  Directory createCourseDir(Directory root, String folder, String courseId) {
    final sep = Platform.pathSeparator;
    final dir = Directory('${root.path}$sep$folder${sep}user_99$sep$courseId')
      ..createSync(recursive: true);
    File('${dir.path}${sep}sample.bin').writeAsStringSync('data');
    return dir;
  }

  test('purgeRemovedCourses deletes stale Hive records and preview + vault dirs while keeping __meta_ and valid courses', () async {
    final box = storage.getUserBox(StorageKeys.coursesBox)!;
    await box.put('c_keep', '{"courseId":"c_keep"}');
    await box.put('c_kicked', '{"courseId":"c_kicked"}');
    await box.put('${StorageKeys.metaPrefix}sync_ts', '12345');

    final keepPreview = createCourseDir(
      tempDir,
      'greyboard_previews',
      'c_keep',
    );
    final kickedPreview = createCourseDir(
      tempDir,
      'greyboard_previews',
      'c_kicked',
    );
    final keepVault = createCourseDir(supportDir, 'greyboard_vault', 'c_keep');
    final kickedVault = createCourseDir(
      supportDir,
      'greyboard_vault',
      'c_kicked',
    );

    final purged = await purger.purgeRemovedCourses(
      boxBaseName: StorageKeys.coursesBox,
      authoritativeCourseIds: const ['c_keep'],
    );

    expect(purged, equals(['c_kicked']));
    expect(box.containsKey('c_keep'), isTrue);
    expect(box.containsKey('c_kicked'), isFalse);
    expect(box.containsKey('${StorageKeys.metaPrefix}sync_ts'), isTrue);

    expect(await keepPreview.exists(), isTrue);
    expect(await keepVault.exists(), isTrue);
    expect(await kickedPreview.exists(), isFalse);
    expect(await kickedVault.exists(), isFalse);
  });

  test('purgeCourse removes course from active, archived, and details boxes plus disk directories', () async {
    final activeBox = storage.getUserBox(StorageKeys.coursesBox)!;
    final archivedBox = storage.getUserBox(StorageKeys.archivedCoursesBox)!;
    final detailsBox = storage.getUserBox(StorageKeys.courseDetailsBox)!;
    await activeBox.put('c_revoked', '{"courseId":"c_revoked"}');
    await archivedBox.put('c_revoked', '{"courseId":"c_revoked"}');
    await detailsBox.put('c_revoked', '{"courseId":"c_revoked"}');

    final previewDir = createCourseDir(
      tempDir,
      'greyboard_previews',
      'c_revoked',
    );
    final vaultDir = createCourseDir(
      supportDir,
      'greyboard_vault',
      'c_revoked',
    );

    await purger.purgeCourse('c_revoked');

    expect(activeBox.containsKey('c_revoked'), isFalse);
    expect(archivedBox.containsKey('c_revoked'), isFalse);
    expect(detailsBox.containsKey('c_revoked'), isFalse);
    expect(await previewDir.exists(), isFalse);
    expect(await vaultDir.exists(), isFalse);
  });

  test('purgeRemovedCourses keeps course_details_box when course still exists in sibling box', () async {
    final activeBox = storage.getUserBox(StorageKeys.coursesBox)!;
    final archivedBox = storage.getUserBox(StorageKeys.archivedCoursesBox)!;
    final detailsBox = storage.getUserBox(StorageKeys.courseDetailsBox)!;
    await activeBox.put('c_archived_now', '{"courseId":"c_archived_now"}');
    await archivedBox.put('c_archived_now', '{"courseId":"c_archived_now"}');
    await detailsBox.put('c_archived_now', '{"courseId":"c_archived_now"}');
    await activeBox.put('c_gone', '{"courseId":"c_gone"}');
    await detailsBox.put('c_gone', '{"courseId":"c_gone"}');

    await purger.purgeRemovedCourses(
      boxBaseName: StorageKeys.coursesBox,
      authoritativeCourseIds: const [],
    );

    expect(detailsBox.containsKey('c_archived_now'), isTrue);
    expect(detailsBox.containsKey('c_gone'), isFalse);
  });

  test('purgeCourse and purgeCourseAnnouncements evict announcements_box, announcement_comments_box, and pdf_reader_state_box and emit events', () async {
    final activeBox = storage.getUserBox(StorageKeys.coursesBox)!;
    final announcementsBox = storage.getUserBox(StorageKeys.announcementsBox)!;
    final commentsBox = storage.getUserBox(
      StorageKeys.announcementCommentsBox,
    )!;
    final pdfBox = storage.getUserBox(StorageKeys.pdfReaderStateBox)!;
    await activeBox.put('c1', '{"courseId":"c1"}');
    await announcementsBox.put('c1', '{"_schemaVersion":1,"items":[]}');
    await announcementsBox.put('c2', '{"_schemaVersion":1,"items":[]}');
    await commentsBox.put('c1::a1', '{"_schemaVersion":1,"items":[]}');
    await commentsBox.put('c1::a2', '{"_schemaVersion":1,"items":[]}');
    await commentsBox.put('c2::a1', '{"_schemaVersion":1,"items":[]}');
    await pdfBox.put('c1::att1', '5');
    await pdfBox.put('c2::att9', '2');

    final purgedAnnouncements = <String>[];
    final sub = purger.announcementsPurgedEvents.listen(
      purgedAnnouncements.add,
    );

    await purger.purgeCourseAnnouncements('c1');
    await Future<void>.delayed(Duration.zero);

    expect(announcementsBox.containsKey('c1'), isFalse);
    expect(announcementsBox.containsKey('c2'), isTrue);
    expect(commentsBox.containsKey('c1::a1'), isFalse);
    expect(commentsBox.containsKey('c1::a2'), isFalse);
    expect(commentsBox.containsKey('c2::a1'), isTrue);
    expect(pdfBox.containsKey('c1::att1'), isFalse);
    expect(pdfBox.containsKey('c2::att9'), isTrue);
    expect(activeBox.containsKey('c1'), isTrue);
    expect(purgedAnnouncements, equals(['c1']));

    await purger.purgeCourse('c2');
    expect(announcementsBox.containsKey('c2'), isFalse);
    expect(commentsBox.containsKey('c2::a1'), isFalse);
    expect(pdfBox.containsKey('c2::att9'), isFalse);
    await sub.cancel();
  });

  test('purgeCourseContent and purgeMaterials evict course_content_box and pdf_reader_state_box and emit events', () async {
    storage.registerUserBox(StorageKeys.courseContentBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final contentBox = storage.getUserBox(StorageKeys.courseContentBox)!;
    final pdfBox = storage.getUserBox(StorageKeys.pdfReaderStateBox)!;

    await contentBox.put(
      'c1',
      '{"_schemaVersion":1,"items":[{"moduleId":"m1","materials":[{"id":"mat1"},{"id":"mat2"}]}]}',
    );
    await contentBox.put(
      'c2',
      '{"_schemaVersion":1,"items":[{"moduleId":"m2","materials":[{"id":"mat9"}]}]}',
    );
    await pdfBox.put('c1::mat1', '3');
    await pdfBox.put('c1::ann1', '8');
    await pdfBox.put('c2::mat9', '5');

    final purgedContent = <String>[];
    final evictedMaterials = <List<String>>[];
    final sub1 = purger.contentPurgedEvents.listen(purgedContent.add);
    final sub2 = purger.materialsEvictedEvents.listen(
      (e) => evictedMaterials.add(e.materialIds),
    );

    await purger.purgeCourseContent('c1');
    await Future<void>.delayed(Duration.zero);

    expect(contentBox.containsKey('c1'), isFalse);
    expect(contentBox.containsKey('c2'), isTrue);
    expect(pdfBox.containsKey('c1::mat1'), isFalse);
    expect(pdfBox.containsKey('c1::ann1'), isTrue);
    expect(pdfBox.containsKey('c2::mat9'), isTrue);
    expect(purgedContent, equals(['c1']));
    expect(evictedMaterials.first, equals(['mat1', 'mat2']));

    await purger.purgeCourse('c2');
    expect(contentBox.containsKey('c2'), isFalse);
    expect(pdfBox.containsKey('c2::mat9'), isFalse);
    await sub1.cancel();
    await sub2.cancel();
  });

  test('purgeCourseContent and purgeCourseAnnouncements isolate content/ vs announcements/ previews and media_player_state_box', () async {
    storage.registerUserBox(StorageKeys.courseContentBox);
    storage.registerUserBox(StorageKeys.mediaPlayerStateBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final mediaBox = storage.getUserBox(StorageKeys.mediaPlayerStateBox)!;
    await mediaBox.put('c1::content::mat1', '12000');
    await mediaBox.put('c1::content::mat2', '24000');
    await mediaBox.put('c1::announcements::att1', '15000');
    await mediaBox.put('c2::content::mat9', '30000');

    final sep = Platform.pathSeparator;
    final contentDir = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_99${sep}c1${sep}content',
    )..createSync(recursive: true);
    final mat1File = File('${contentDir.path}${sep}mat1.mp4')
      ..writeAsStringSync('v1');
    final mat2File = File('${contentDir.path}${sep}mat2.mp4')
      ..writeAsStringSync('v2');

    final annDir = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_99${sep}c1${sep}announcements',
    )..createSync(recursive: true);
    final annFile = File('${annDir.path}${sep}att1.mp3')
      ..writeAsStringSync('a1');

    // Selective material delete removes only mat1.
    await purger.purgeMaterials('c1', ['mat1']);
    expect(await mat1File.exists(), isFalse);
    expect(await mat2File.exists(), isTrue);
    expect(mediaBox.containsKey('c1::content::mat1'), isFalse);
    expect(mediaBox.containsKey('c1::content::mat2'), isTrue);
    expect(mediaBox.containsKey('c1::announcements::att1'), isTrue);

    // Purge content clears content/ and content:: keys while keeping announcements/.
    await purger.purgeCourseContent('c1');
    expect(await contentDir.exists(), isFalse);
    expect(await annFile.exists(), isTrue);
    expect(mediaBox.containsKey('c1::content::mat2'), isFalse);
    expect(mediaBox.containsKey('c1::announcements::att1'), isTrue);

    // Purge announcements clears announcements/ and announcements:: keys.
    await purger.purgeCourseAnnouncements('c1');
    expect(await annDir.exists(), isFalse);
    expect(mediaBox.containsKey('c1::announcements::att1'), isFalse);
    expect(mediaBox.containsKey('c2::content::mat9'), isTrue);

    await purger.purgeCourse('c2');
    expect(mediaBox.containsKey('c2::content::mat9'), isFalse);
  });

  test('purgeVaultScope, purgeVaultItems, purgeCourseContent, and purgeCourseAnnouncements selectively clean .gbenc and offline_vault_index_box', () async {
    storage.registerUserBox(StorageKeys.courseContentBox);
    storage.registerUserBox(StorageKeys.offlineVaultIndexBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final vaultBox = storage.getUserBox(StorageKeys.offlineVaultIndexBox)!;
    final now = DateTime.now().toUtc();
    await vaultBox.put(
      'c1',
      OfflineVaultCourseManifest(
        courseId: 'c1',
        updatedAt: now,
        savedTabs: const {'announcements', 'content'},
        itemsById: {
          'att1': OfflineVaultItemRecord(
            itemId: 'att1',
            scope: 'announcements',
            fileName: 'a.pdf',
            fileExtension: 'pdf',
            originalSizeBytes: 100,
            encryptedSizeBytes: 136,
            endpointPath: '/a',
            savedAt: now,
          ),
          'mat1': OfflineVaultItemRecord(
            itemId: 'mat1',
            scope: 'content',
            fileName: 'v1.mp4',
            fileExtension: 'mp4',
            originalSizeBytes: 200,
            encryptedSizeBytes: 236,
            endpointPath: '/m1',
            savedAt: now,
          ),
          'mat2': OfflineVaultItemRecord(
            itemId: 'mat2',
            scope: 'content',
            fileName: 'v2.mp4',
            fileExtension: 'mp4',
            originalSizeBytes: 300,
            encryptedSizeBytes: 336,
            endpointPath: '/m2',
            savedAt: now,
          ),
        },
      ).encodeEnvelope(),
    );

    final sep = Platform.pathSeparator;
    final annFile =
        File(
            '${supportDir.path}${sep}greyboard_vault${sep}user_99${sep}c1${sep}announcements${sep}att1.gbenc',
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('enc_a');
    final mat1File =
        File(
            '${supportDir.path}${sep}greyboard_vault${sep}user_99${sep}c1${sep}content${sep}mat1.gbenc',
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('enc_m1');
    final mat2File =
        File(
            '${supportDir.path}${sep}greyboard_vault${sep}user_99${sep}c1${sep}content${sep}mat2.gbenc',
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('enc_m2');

    // Delete single material mat1
    await purger.purgeMaterials('c1', ['mat1']);
    expect(await mat1File.exists(), isFalse);
    expect(await mat2File.exists(), isTrue);
    expect(await annFile.exists(), isTrue);

    // Purge content scope keeps announcements intact
    await purger.purgeCourseContent('c1');
    expect(await mat2File.exists(), isFalse);
    expect(await annFile.exists(), isTrue);
    final afterContent = OfflineVaultCourseManifest.decodeEnvelope(
      vaultBox.get('c1'),
    )!;
    expect(afterContent.savedTabs, equals({'announcements'}));
    expect(afterContent.itemsById.keys, equals(['att1']));

    // Purge announcements clears remaining entry & key
    await purger.purgeCourseAnnouncements('c1');
    expect(await annFile.exists(), isFalse);
    expect(vaultBox.containsKey('c1'), isFalse);
  });

  test('purgeCoursePeople clears course_people_box and emits event without touching announcements or content', () async {
    storage.registerUserBox(StorageKeys.coursePeopleBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final peopleBox = storage.getUserBox(StorageKeys.coursePeopleBox)!;
    final annBox = storage.getUserBox(StorageKeys.announcementsBox)!;
    final contentBox = storage.getUserBox(StorageKeys.courseContentBox)!;
    await peopleBox.put('c1', '{"courseId":"c1"}');
    await peopleBox.put('c2', '{"courseId":"c2"}');
    await annBox.put('c1', '{"items":[]}');
    await contentBox.put('c1', '{"items":[]}');

    final purgedIds = <String>[];
    final sub = purger.peoplePurgedEvents.listen(purgedIds.add);
    addTearDown(sub.cancel);

    await purger.purgeCoursePeople('c1');
    await Future<void>.delayed(Duration.zero);

    expect(peopleBox.containsKey('c1'), isFalse);
    expect(peopleBox.containsKey('c2'), isTrue);
    expect(annBox.containsKey('c1'), isTrue);
    expect(contentBox.containsKey('c1'), isTrue);
    expect(purgedIds, equals(['c1']));

    // Full purgeCourse also removes remaining course_people_box entries.
    await purger.purgeCourse('c2');
    expect(peopleBox.containsKey('c2'), isFalse);
  });

  test('purgeCourseAttendance clears course_attendance_box and emits event without touching people or content', () async {
    storage.registerUserBox(StorageKeys.courseAttendanceBox);
    storage.registerUserBox(StorageKeys.coursePeopleBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final attBox = storage.getUserBox(StorageKeys.courseAttendanceBox)!;
    final peopleBox = storage.getUserBox(StorageKeys.coursePeopleBox)!;
    final contentBox = storage.getUserBox(StorageKeys.courseContentBox)!;
    await attBox.put('c1', '{"courseId":"c1"}');
    await attBox.put('c2', '{"courseId":"c2"}');
    await peopleBox.put('c1', '{"courseId":"c1"}');
    await contentBox.put('c1', '{"items":[]}');

    final purgedIds = <String>[];
    final sub = purger.attendancePurgedEvents.listen(purgedIds.add);
    addTearDown(sub.cancel);

    await purger.purgeCourseAttendance('c1');
    await Future<void>.delayed(Duration.zero);

    expect(attBox.containsKey('c1'), isFalse);
    expect(attBox.containsKey('c2'), isTrue);
    expect(peopleBox.containsKey('c1'), isTrue);
    expect(contentBox.containsKey('c1'), isTrue);
    expect(purgedIds, equals(['c1']));

    // Full purgeCourse also removes remaining course_attendance_box entries.
    await purger.purgeCourse('c2');
    expect(attBox.containsKey('c2'), isFalse);
  });

  test('purgeCourseCalendar clears course_calendar_box and emits event without touching attendance or content', () async {
    storage.registerUserBox(StorageKeys.courseCalendarBox);
    storage.registerUserBox(StorageKeys.courseAttendanceBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final calBox = storage.getUserBox(StorageKeys.courseCalendarBox)!;
    final attBox = storage.getUserBox(StorageKeys.courseAttendanceBox)!;
    final contentBox = storage.getUserBox(StorageKeys.courseContentBox)!;
    await calBox.put('c1', '{"_schemaVersion":1,"items":[]}');
    await calBox.put('c2', '{"_schemaVersion":1,"items":[]}');
    await attBox.put('c1', '{"courseId":"c1"}');
    await contentBox.put('c1', '{"items":[]}');

    final purgedIds = <String>[];
    final sub = purger.calendarPurgedEvents.listen(purgedIds.add);
    addTearDown(sub.cancel);

    await purger.purgeCourseCalendar('c1');
    await Future<void>.delayed(Duration.zero);

    expect(calBox.containsKey('c1'), isFalse);
    expect(calBox.containsKey('c2'), isTrue);
    expect(attBox.containsKey('c1'), isTrue);
    expect(contentBox.containsKey('c1'), isTrue);
    expect(purgedIds, equals(['c1']));

    await purger.purgeCourse('c2');
    expect(calBox.containsKey('c2'), isFalse);
  });

  test('purgeCourseClasswork clears assignments_box, quizzes_box, and classwork previews without touching announcements or calendar', () async {
    storage.registerUserBox(StorageKeys.assignmentsBox);
    storage.registerUserBox(StorageKeys.quizzesBox);
    storage.registerUserBox(StorageKeys.courseCalendarBox);
    storage.registerUserBox(StorageKeys.mediaPlayerStateBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final assignmentsBox = storage.getUserBox(StorageKeys.assignmentsBox)!;
    final quizzesBox = storage.getUserBox(StorageKeys.quizzesBox)!;
    final annBox = storage.getUserBox(StorageKeys.announcementsBox)!;
    final calBox = storage.getUserBox(StorageKeys.courseCalendarBox)!;
    final mediaBox = storage.getUserBox(StorageKeys.mediaPlayerStateBox)!;

    await assignmentsBox.put('c1', '{"_schemaVersion":1,"assignments":[]}');
    await assignmentsBox.put('c2', '{"_schemaVersion":1,"assignments":[]}');
    await quizzesBox.put('c1', '{"_schemaVersion":1,"items":[]}');
    await quizzesBox.put('c2', '{"_schemaVersion":1,"items":[]}');
    await annBox.put('c1', '{"items":[]}');
    await calBox.put('c1', '{"_schemaVersion":1,"items":[]}');
    await mediaBox.put('c1::classwork::att1', 'position=12');
    await mediaBox.put('c1::content::mat1', 'position=34');

    final sep = Platform.pathSeparator;
    final classworkPreviewDir = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_99${sep}c1${sep}classwork',
    )..createSync(recursive: true);
    File('${classworkPreviewDir.path}${sep}video.mp4').writeAsStringSync('vid');

    final purgedIds = <String>[];
    final sub = purger.classworkPurgedEvents.listen(purgedIds.add);
    addTearDown(sub.cancel);

    await purger.purgeCourseClasswork('c1');
    await Future<void>.delayed(Duration.zero);

    expect(assignmentsBox.containsKey('c1'), isFalse);
    expect(assignmentsBox.containsKey('c2'), isTrue);
    expect(quizzesBox.containsKey('c1'), isFalse);
    expect(quizzesBox.containsKey('c2'), isTrue);
    expect(annBox.containsKey('c1'), isTrue);
    expect(calBox.containsKey('c1'), isTrue);
    expect(mediaBox.containsKey('c1::classwork::att1'), isFalse);
    expect(mediaBox.containsKey('c1::content::mat1'), isTrue);
    expect(await classworkPreviewDir.exists(), isFalse);
    expect(purgedIds, equals(['c1']));

    // Full purgeCourse also removes remaining assignments_box & quizzes_box entries.
    await purger.purgeCourse('c2');
    expect(assignmentsBox.containsKey('c2'), isFalse);
    expect(quizzesBox.containsKey('c2'), isFalse);
  });

  test('purgeCourseClasswork deletes greyboard_vault classwork scope and prunes classwork entries from offline_vault_index_box', () async {
    storage.registerUserBox(StorageKeys.assignmentsBox);
    storage.registerUserBox(StorageKeys.quizzesBox);
    storage.registerUserBox(StorageKeys.offlineVaultIndexBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final vaultBox = storage.getUserBox(StorageKeys.offlineVaultIndexBox)!;
    final now = DateTime.now().toUtc();
    await vaultBox.put(
      'c1',
      OfflineVaultCourseManifest(
        courseId: 'c1',
        updatedAt: now,
        savedTabs: const {'announcements', 'classwork', 'content'},
        metadataCounts: const {
          'announcements': 1,
          'classwork': 2,
          'content': 1,
        },
        itemsById: {
          'att_ann': OfflineVaultItemRecord(
            itemId: 'att_ann',
            scope: 'announcements',
            fileName: 'a.pdf',
            fileExtension: 'pdf',
            originalSizeBytes: 100,
            encryptedSizeBytes: 136,
            endpointPath: '/a',
            savedAt: now,
          ),
          'att_cw': OfflineVaultItemRecord(
            itemId: 'att_cw',
            scope: 'classwork',
            fileName: 'brief.pdf',
            fileExtension: 'pdf',
            originalSizeBytes: 250,
            encryptedSizeBytes: 286,
            endpointPath: '/cw',
            savedAt: now,
          ),
        },
      ).encodeEnvelope(),
    );

    final sep = Platform.pathSeparator;
    final annVaultFile =
        File(
            '${supportDir.path}${sep}greyboard_vault${sep}user_99${sep}c1${sep}announcements${sep}att_ann.gbenc',
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('enc_ann');
    final cwVaultFile =
        File(
            '${supportDir.path}${sep}greyboard_vault${sep}user_99${sep}c1${sep}classwork${sep}att_cw.gbenc',
          )
          ..createSync(recursive: true)
          ..writeAsStringSync('enc_cw');

    await purger.purgeCourseClasswork('c1');

    expect(await cwVaultFile.exists(), isFalse);
    expect(await annVaultFile.exists(), isTrue);
    final updated = OfflineVaultCourseManifest.decodeEnvelope(
      vaultBox.get('c1'),
    )!;
    expect(updated.savedTabs, equals({'announcements', 'content'}));
    expect(updated.itemsById.keys, equals(['att_ann']));
    expect(updated.metadataCounts.containsKey('classwork'), isFalse);
    expect(updated.metadataCounts['announcements'], equals(1));
  });

  test('notifyCourseCalendarInvalidated emits courseId on calendarInvalidatedEvents', () async {
    final invalidatedIds = <String>[];
    final sub = purger.calendarInvalidatedEvents.listen(invalidatedIds.add);
    addTearDown(sub.cancel);

    purger.notifyCourseCalendarInvalidated('c_cal');
    await Future<void>.delayed(Duration.zero);

    expect(invalidatedIds, equals(['c_cal']));
  });

  test('purgeCourseGrades and notifyCourseGradesInvalidated evict course_grades_box and emit events', () async {
    storage.registerUserBox(StorageKeys.courseGradesBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_99');

    final gradesBox = storage.getUserBox(StorageKeys.courseGradesBox)!;
    await gradesBox.put('c1', '{"_schemaVersion":1,"courseId":"c1"}');
    await gradesBox.put('c2', '{"_schemaVersion":1,"courseId":"c2"}');

    final purgedIds = <String>[];
    final invalidatedIds = <String>[];
    final pSub = purger.gradesPurgedEvents.listen(purgedIds.add);
    final iSub = purger.gradesInvalidatedEvents.listen(invalidatedIds.add);
    addTearDown(() async {
      await pSub.cancel();
      await iSub.cancel();
    });

    purger.notifyCourseGradesInvalidated('c1');
    await purger.purgeCourseGrades('c1');
    await Future<void>.delayed(Duration.zero);

    expect(gradesBox.containsKey('c1'), isFalse);
    expect(gradesBox.containsKey('c2'), isTrue);
    expect(purgedIds, equals(['c1']));
    expect(invalidatedIds, equals(['c1']));

    await purger.purgeCourse('c2');
    expect(gradesBox.containsKey('c2'), isFalse);
  });
}
