import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/constants/storage_keys.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> data = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => data[key];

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
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data.remove(key);
  }
}

void main() {
  group('SecureTokenStorage rememberMe isolation', () {
    test('ephemeral session (rememberMe == false) never leaks tokens to FlutterSecureStorage across silent refreshes', () async {
      final sec = _InMemorySecureStorage();
      final storage = SecureTokenStorage(secureStorage: sec);

      await storage.saveSession(
        accessToken: 'acc-1',
        refreshToken: 'ref-1',
        userId: 'uid-99',
        userFullName: 'Temp User',
        email: 'temp@fcai.edu.eg',
        role: 'User',
        rememberMe: false,
        needsProfileCompletion: true,
      );

      // Zero tokens persisted to disk; only ephemeralUserIdKey recorded for cleanup.
      expect(sec.data[StorageKeys.accessTokenKey], isNull);
      expect(sec.data[StorageKeys.refreshTokenKey], isNull);
      expect(sec.data[StorageKeys.ephemeralUserIdKey], equals('uid-99'));
      expect(await storage.getAccessToken(), equals('acc-1'));
      expect(await storage.getRefreshToken(), equals('ref-1'));

      // Silent token rotation during the active process stays strictly in memory.
      await storage.saveTokens(accessToken: 'acc-2', refreshToken: 'ref-2');
      expect(sec.data[StorageKeys.accessTokenKey], isNull);
      expect(sec.data[StorageKeys.refreshTokenKey], isNull);
      expect(await storage.getAccessToken(), equals('acc-2'));
      expect(await storage.getRefreshToken(), equals('ref-2'));

      // Cold restart (new SecureTokenStorage instance) finds no persisted session.
      final coldBootStorage = SecureTokenStorage(secureStorage: sec);
      expect(await coldBootStorage.readSessionSnapshot(), isNull);
      expect(
        await coldBootStorage.getPendingEphemeralUserId(),
        equals('uid-99'),
      );
    });

    test(
      'rememberMe == true persists full session snapshot across cold restarts',
      () async {
        final sec = _InMemorySecureStorage();
        final storage = SecureTokenStorage(secureStorage: sec);

        await storage.saveSession(
          accessToken: 'acc-p',
          refreshToken: 'ref-p',
          userId: 'uid-1',
          userFullName: 'Persisted User',
          email: 'p@fcai.edu.eg',
          role: 'Admin',
          rememberMe: true,
          needsProfileCompletion: false,
        );

        final coldBoot = SecureTokenStorage(secureStorage: sec);
        final snapshot = await coldBoot.readSessionSnapshot();
        expect(snapshot, isNotNull);
        expect(snapshot!.userId, equals('uid-1'));
        expect(snapshot.role, equals('Admin'));
        expect(snapshot.refreshToken, equals('ref-p'));
        expect(snapshot.rememberMe, isTrue);
      },
    );
  });
}
