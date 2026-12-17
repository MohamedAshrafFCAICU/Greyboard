import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/encrypted_course_vault_service.dart';
import 'package:grey_board/core/services/gbenc_chunk_cipher.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => store[key];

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
      store.remove(key);
    } else {
      store[key] = value;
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
    store.remove(key);
  }
}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late _FakeSecureStorage secureStorage;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late _MockApiClient apiClient;
  late _MockDio dio;
  late EncryptedCourseVaultService vaultService;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_vault_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_vault_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_vault_sup_');
    Hive.init(hiveDir.path);

    secureStorage = _FakeSecureStorage();
    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.offlineVaultIndexBox);
    await storage.initEncryption(secureStorage, bypassEncryptionForTest: true);
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_a');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);

    vaultService = EncryptedCourseVaultService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      secureStorage: secureStorage,
      cipher: const GbencChunkCipher(chunkSize: 32 * 1024),
      supportDirectoryProvider: () async => supportDir,
    );
  });

  tearDown(() async {
    await vaultService.dispose();
    await Hive.close();
    storage.resetForTest();
    for (final dir in [hiveDir, tempDir, supportDir]) {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  });

  final pdfBytes = Uint8List.fromList([
    0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37, // %PDF-1.7
    ...List<int>.filled(1024, 0x41),
  ]);

  test('downloadAndEncryptItem stores AES-256-GCM .gbenc, removes .part staging, updates index & supports IOfflineVaultReader', () async {
    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        deleteOnError: any(named: 'deleteOnError'),
        cancelToken: any(named: 'cancelToken'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
      ),
    ).thenAnswer((invocation) async {
      final savePath = invocation.positionalArguments[1] as String;
      await File(savePath).writeAsBytes(pdfBytes);
      return Response<dynamic>(
        requestOptions: RequestOptions(path: '/dl'),
        statusCode: 200,
        headers: Headers.fromMap({
          'content-type': ['application/pdf'],
        }),
      );
    });

    final record = await vaultService.downloadAndEncryptItem(
      courseId: 'c1',
      scope: 'announcements',
      itemId: 'att1',
      endpointPath: '/api/course/c1/announcements/a1/attachments/att1/download',
      fileName: 'notes.pdf',
      fileExtension: 'pdf',
      expectedSizeBytes: pdfBytes.length,
    );

    expect(record.originalSizeBytes, equals(pdfBytes.length));
    expect(record.encryptedSizeBytes, greaterThan(pdfBytes.length));
    expect(
      secureStorage.store.containsKey(
        StorageKeys.offlineVaultMasterKey('user_a'),
      ),
      isTrue,
    );
    expect(await vaultService.hasItem(courseId: 'c1', itemId: 'att1'), isTrue);

    final decryptedBytes = await vaultService.readDecryptedBytes(
      courseId: 'c1',
      itemId: 'att1',
    );
    expect(decryptedBytes, equals(pdfBytes));

    final outFile = File('${tempDir.path}/out.pdf');
    final decFile = await vaultService.decryptToFile(
      courseId: 'c1',
      itemId: 'att1',
      destinationFile: outFile,
    );
    expect(decFile, isNotNull);
    expect(await outFile.readAsBytes(), equals(pdfBytes));
    expect(
      await vaultService.getTotalVaultUsageBytes(),
      equals(record.encryptedSizeBytes),
    );

    // Zero .part leftovers inside greyboard_vault
    final vaultDir = Directory('${supportDir.path}/greyboard_vault');
    final partFiles = await vaultDir
        .list(recursive: true)
        .where((e) => e.path.endsWith('.part'))
        .toList();
    expect(partFiles, isEmpty);
  });

  test(
    'tampered .gbenc on disk purges item + index and returns null cleanly',
    () async {
      when(
        () => dio.download(
          any(),
          any(),
          options: any(named: 'options'),
          deleteOnError: any(named: 'deleteOnError'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((invocation) async {
        final savePath = invocation.positionalArguments[1] as String;
        await File(savePath).writeAsBytes(pdfBytes);
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/dl'),
          statusCode: 200,
        );
      });

      await vaultService.downloadAndEncryptItem(
        courseId: 'c1',
        scope: 'content',
        itemId: 'mat1',
        endpointPath: '/api/dl',
        fileName: 'lecture.pdf',
        fileExtension: 'pdf',
      );

      final gbencFile = File(
        '${supportDir.path}/greyboard_vault/user_a/c1/content/mat1.gbenc',
      );
      final bytes = await gbencFile.readAsBytes();
      await gbencFile.writeAsBytes(<int>[
        ...bytes,
        0x00,
      ]); // Trailing corruption

      final result = await vaultService.readDecryptedBytes(
        courseId: 'c1',
        itemId: 'mat1',
      );
      expect(result, isNull);
      expect(await gbencFile.exists(), isFalse);
      expect(
        await vaultService.hasItem(courseId: 'c1', itemId: 'mat1'),
        isFalse,
      );
    },
  );

  test(
    '403 revocation during download deletes staging .part and purges course',
    () async {
      await storage.getUserBox(StorageKeys.coursesBox)!.put('c1', '{}');

      when(
        () => dio.download(
          any(),
          any(),
          options: any(named: 'options'),
          deleteOnError: any(named: 'deleteOnError'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/dl'),
          response: Response(
            requestOptions: RequestOptions(path: '/dl'),
            statusCode: 403,
            data: {'message': 'Forbidden'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await expectLater(
        vaultService.downloadAndEncryptItem(
          courseId: 'c1',
          scope: 'content',
          itemId: 'mat1',
          endpointPath: '/dl',
          fileName: 'lecture.pdf',
          fileExtension: 'pdf',
        ),
        throwsA(isA<CourseAccessRevokedException>()),
      );
      expect(
        storage.getUserBox(StorageKeys.coursesBox)!.containsKey('c1'),
        isFalse,
      );
    },
  );

  test('non-revocation ResponseBody 403 (DEVICE_LOCKED) on vault download keeps course caches intact', () async {
    await storage.getUserBox(StorageKeys.coursesBox)!.put('c1', '{}');

    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        deleteOnError: any(named: 'deleteOnError'),
        cancelToken: any(named: 'cancelToken'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/dl'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/dl'),
          statusCode: 403,
          data: ResponseBody.fromString(
            '{"errorCode":"DEVICE_LOCKED","message":"This course is locked to the device registered when you joined."}',
            403,
          ),
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      vaultService.downloadAndEncryptItem(
        courseId: 'c1',
        scope: 'content',
        itemId: 'mat1',
        endpointPath: '/dl?mode=view',
        fileName: 'lecture.pdf',
        fileExtension: 'pdf',
      ),
      throwsA(isA<ServerException>()),
    );
    expect(
      storage.getUserBox(StorageKeys.coursesBox)!.containsKey('c1'),
      isTrue,
    );
  });

  test('markTabsSaved persists metadataCounts and purgeCourseClasswork deletes classwork scope and emits vaultChangedEvents', () async {
    storage.registerUserBox(StorageKeys.assignmentsBox);
    storage.registerUserBox(StorageKeys.quizzesBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_a');

    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        deleteOnError: any(named: 'deleteOnError'),
        cancelToken: any(named: 'cancelToken'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
      ),
    ).thenAnswer((invocation) async {
      final savePath = invocation.positionalArguments[1] as String;
      await File(savePath).writeAsBytes(pdfBytes);
      return Response<dynamic>(
        requestOptions: RequestOptions(path: '/dl'),
        statusCode: 200,
        headers: Headers.fromMap({
          'content-type': ['application/pdf'],
        }),
      );
    });

    await vaultService.downloadAndEncryptItem(
      courseId: 'c1',
      scope: 'classwork',
      itemId: 'cw_att1',
      endpointPath:
          '/api/course/c1/assignments/a1/attachments/cw_att1/download',
      fileName: 'brief.pdf',
      fileExtension: 'pdf',
    );
    await vaultService.markTabsSaved(
      courseId: 'c1',
      tabs: const {'classwork'},
      metadataCounts: const {'classwork': 3},
    );

    final before = vaultService.getCourseManifestSync('c1')!;
    expect(before.savedTabs, contains('classwork'));
    expect(before.metadataCountForScope('classwork'), equals(3));
    expect(
      await vaultService.hasItem(courseId: 'c1', itemId: 'cw_att1'),
      isTrue,
    );

    final changed = <String>[];
    final sub = vaultService.vaultChangedEvents.listen(changed.add);
    addTearDown(sub.cancel);

    await purger.purgeCourseClasswork('c1');
    await Future<void>.delayed(Duration.zero);

    expect(changed, contains('c1'));
    expect(
      await vaultService.hasItem(courseId: 'c1', itemId: 'cw_att1'),
      isFalse,
    );
    expect(vaultService.getCourseManifestSync('c1'), isNull);
  });
}
