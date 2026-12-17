import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/services/i_notification_service.dart';
import 'package:grey_board/core/services/session_manager.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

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

class _InMemoryTokenStorage extends Fake implements ITokenStorage {
  String? accessToken;
  String? refreshToken;

  _InMemoryTokenStorage({this.accessToken, this.refreshToken});

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }
}

class _MockNotificationService extends Mock implements INotificationService {}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late StorageService storage;
  late _InMemoryTokenStorage tokenStorage;
  late _MockNotificationService notifications;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_session_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_session_tmp_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox('courses_box');
    await storage.initEncryption(
      _InMemorySecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);

    tokenStorage = _InMemoryTokenStorage(
      accessToken: 'jwt-access',
      refreshToken: 'jwt-refresh',
    );
    notifications = _MockNotificationService();
    when(() => notifications.cancelAll()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('logoutAndWipe deletes user Hive boxes, preview dir, tokens, and resets hydration even if remote logout fails', () async {
    await storage.openUserBoxes('user_42');
    await storage.getUserBox('courses_box')!.put('c1', '{"title":"CS"}');
    await storage.setBoxHydrated('courses', true);

    final previewDir = Directory(
      '${tempDir.path}${Platform.pathSeparator}greyboard_previews${Platform.pathSeparator}user_42',
    )..createSync(recursive: true);
    final previewFile = File(
      '${previewDir.path}${Platform.pathSeparator}lecture.pdf',
    )..writeAsStringSync('pdf-bytes');
    expect(await previewFile.exists(), isTrue);

    final proctoringDir = Directory(
      '${tempDir.path}${Platform.pathSeparator}greyboard_quiz_proctoring',
    )..createSync(recursive: true);
    final proctoringFile = File(
      '${proctoringDir.path}${Platform.pathSeparator}rec_1.mp4',
    )..writeAsStringSync('video-bytes');
    expect(await proctoringFile.exists(), isTrue);

    final vaultDir = Directory(
      '${tempDir.path}${Platform.pathSeparator}greyboard_vault${Platform.pathSeparator}user_42',
    )..createSync(recursive: true);
    final vaultFile = File(
      '${vaultDir.path}${Platform.pathSeparator}module_1.enc',
    )..writeAsStringSync('encrypted-bytes');
    expect(await vaultFile.exists(), isTrue);

    var hydrationResetCalled = false;
    var widgetCleared = false;
    String? sentRefreshToken;

    final manager = SessionManager(
      storageService: storage,
      tokenStorage: tokenStorage,
      notificationService: notifications,
      onRemoteLogout: (rt) async {
        sentRefreshToken = rt;
        throw Exception('network down');
      },
      onClearHomeWidget: () async {
        widgetCleared = true;
      },
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => tempDir,
    );
    manager.registerHydrationReset(() {
      hydrationResetCalled = true;
    });

    await manager.logoutAndWipe();

    expect(sentRefreshToken, equals('jwt-refresh'));
    expect(widgetCleared, isTrue);
    expect(hydrationResetCalled, isTrue);
    expect(await tokenStorage.getAccessToken(), isNull);
    expect(await tokenStorage.getRefreshToken(), isNull);
    expect(storage.activeUserId, isEmpty);
    expect(storage.isUserContextActive, isFalse);
    expect(await Hive.boxExists('courses_box_user_42'), isFalse);
    expect(await previewDir.exists(), isFalse);
    expect(await proctoringDir.exists(), isFalse);
    expect(await vaultDir.exists(), isFalse);
    verify(() => notifications.cancelAll()).called(1);
  });

  test('logoutAndWipe invokes onBeforeRemoteLogout before onRemoteLogout and clearTokens, and never blocks if it throws', () async {
    final callOrder = <String>[];

    final manager = SessionManager(
      storageService: storage,
      tokenStorage: tokenStorage,
      notificationService: notifications,
      onBeforeRemoteLogout: () async {
        expect(await tokenStorage.getAccessToken(), equals('jwt-access'));
        callOrder.add('beforeRemoteLogout');
        throw Exception('unregister failed offline');
      },
      onRemoteLogout: (_) async {
        callOrder.add('remoteLogout');
      },
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => tempDir,
    );

    await manager.logoutAndWipe();

    expect(callOrder, equals(['beforeRemoteLogout', 'remoteLogout']));
    expect(await tokenStorage.getAccessToken(), isNull);
    expect(await tokenStorage.getRefreshToken(), isNull);
  });
}
