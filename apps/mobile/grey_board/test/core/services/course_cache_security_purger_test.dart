import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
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
}
