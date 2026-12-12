import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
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
  }) async {
    return _store[key];
  }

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
  late Directory tempDir;
  late _InMemorySecureStorage secureStorage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fs_hive_enc_test_');
    Hive.init(tempDir.path);
    secureStorage = _InMemorySecureStorage();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('StorageService HiveAesCipher encryption', () {
    test('initEncryption generates 256-bit key, persists across restarts, and encrypts boxes on disk', () async {
      final storage = StorageService();
      storage.registerUserBox('items_box');
      await storage.initEncryption(secureStorage);

      final encodedKey = await secureStorage.read(
        key: StorageKeys.hiveEncryptionKey,
      );
      expect(encodedKey, isNotNull);
      expect(base64Url.decode(encodedKey!).length, 32);

      await storage.initGlobal(skipInitFlutter: true);
      await storage.openUserBoxes('user_enc_1');
      await storage
          .getUserBox('items_box')!
          .put('item_1', '{"title":"Secret Item"}');
      await storage.userProfileBox.put('CACHED_USER', '{"username":"alice"}');

      await storage.closeUserBoxes();
      await Hive.close();

      // Re-initialize with the same persisted key
      Hive.init(tempDir.path);
      final restarted = StorageService();
      restarted.registerUserBox('items_box');
      await restarted.initEncryption(secureStorage);
      await restarted.initGlobal(skipInitFlutter: true);
      await restarted.openUserBoxes('user_enc_1');

      expect(
        restarted.getUserBox('items_box')!.get('item_1'),
        equals('{"title":"Secret Item"}'),
      );
      expect(
        restarted.userProfileBox.get('CACHED_USER'),
        equals('{"username":"alice"}'),
      );

      // Verify raw .hive file on disk does not contain plaintext content
      final hiveFile = File('${tempDir.path}/items_box_user_enc_1.hive');
      expect(await hiveFile.exists(), isTrue);
      final rawBytes = await hiveFile.readAsBytes();
      final rawString = String.fromCharCodes(rawBytes);
      expect(rawString.contains('Secret Item'), isFalse);

      await restarted.closeUserBoxes();
    });

    test('pre-existing unencrypted boxes are cleanly discarded when encryption key is initialized', () async {
      // Simulate legacy unencrypted box written before encryption was enabled
      final legacyBox = await Hive.openBox<String>('items_box_user_legacy');
      await legacyBox.put('legacy_key', '{"title":"Old Plaintext"}');
      await legacyBox.close();
      await Hive.close();

      Hive.init(tempDir.path);
      final storage = StorageService();
      storage.registerUserBox('items_box');
      await storage.initEncryption(secureStorage);
      await storage.initGlobal(skipInitFlutter: true);
      await storage.openUserBoxes('user_legacy');

      // Legacy unencrypted entry is discarded, box opens cleanly encrypted
      expect(storage.getUserBox('items_box')!.get('legacy_key'), isNull);
      await storage
          .getUserBox('items_box')!
          .put('new_key', '{"title":"Encrypted"}');
      expect(
        storage.getUserBox('items_box')!.get('new_key'),
        equals('{"title":"Encrypted"}'),
      );

      await storage.closeUserBoxes();
    });

    test('openEncryptedBox recovers from wrong cipher / corrupt box after Keystore reset without throwing', () async {
      final storage = StorageService();
      storage.registerUserBox('items_box');
      await storage.initEncryption(secureStorage);
      await storage.initGlobal(skipInitFlutter: true);
      await storage.openUserBoxes('user_corrupt');
      await storage.getUserBox('items_box')!.put('k1', 'v1');
      await storage.closeUserBoxes();
      await Hive.close();

      // Simulate key reset (e.g. Android Keystore resetOnError wiping the old key)
      await secureStorage.write(
        key: StorageKeys.hiveEncryptionKey,
        value: null,
      );
      Hive.init(tempDir.path);
      final recovered = StorageService();
      recovered.registerUserBox('items_box');
      await recovered.initEncryption(secureStorage);
      await recovered.initGlobal(skipInitFlutter: true);
      await recovered.openUserBoxes('user_corrupt');

      expect(recovered.getUserBox('items_box')!.isOpen, isTrue);
      expect(recovered.getUserBox('items_box')!.get('k1'), isNull);
      await recovered.closeUserBoxes();
    });

    test(
      'bypassEncryptionForTest allows unencrypted boxes in unit tests',
      () async {
        final storage = StorageService();
        storage.registerUserBox('items_box');
        await storage.initEncryption(
          secureStorage,
          bypassEncryptionForTest: true,
        );
        await storage.initGlobal(skipInitFlutter: true);
        await storage.openUserBoxes('test_user');

        await storage.getUserBox('items_box')!.put('plain', 'value');
        expect(storage.getUserBox('items_box')!.get('plain'), equals('value'));
        expect(
          await secureStorage.read(key: StorageKeys.hiveEncryptionKey),
          isNull,
        );
        await storage.closeUserBoxes();
      },
    );
  });
}
