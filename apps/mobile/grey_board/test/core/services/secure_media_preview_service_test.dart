import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/constants/media_limits.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/offline_vault_reader.dart';
import 'package:grey_board/core/services/secure_media_preview_service.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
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
  late _MockApiClient apiClient;
  late _MockDio dio;
  late SecureMediaPreviewService service;

  final validMp4Bytes = <int>[
    0x00,
    0x00,
    0x00,
    0x18,
    0x66,
    0x74,
    0x79,
    0x70,
    0x69,
    0x73,
    0x6F,
    0x6D,
    0x00,
    0x00,
    0x02,
    0x00,
  ];
  final validMp3Bytes = <int>[
    0x49,
    0x44,
    0x33,
    0x03,
    0x00,
    0x00,
    0x00,
    0x00,
    0x00,
    0x10,
  ];

  setUpAll(() {
    registerFallbackValue(Options());
    registerFallbackValue(File('dummy'));
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_med_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_med_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_med_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.announcementCommentsBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
    storage.registerUserBox(StorageKeys.pdfReaderStateBox);
    storage.registerUserBox(StorageKeys.mediaPlayerStateBox);

    await storage.initEncryption(
      _FakeSecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_1');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );

    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);

    service = SecureMediaPreviewService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      tempDirectoryProvider: () async => tempDir,
      maxTotalBytes: 40,
      maxFiles: 2,
    );
  });

  tearDown(() async {
    await service.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  void stubDownload(List<int> bytes, {String contentType = 'video/mp4'}) {
    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
        deleteOnError: any(named: 'deleteOnError'),
      ),
    ).thenAnswer((invocation) async {
      final savePath = invocation.positionalArguments[1] as String;
      final file = File(savePath);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      final onProgress =
          invocation.namedArguments[#onReceiveProgress]
              as void Function(int, int)?;
      onProgress?.call(bytes.length, bytes.length);
      return Response<dynamic>(
        requestOptions: RequestOptions(path: '/download'),
        statusCode: 200,
        headers: Headers.fromMap({
          'content-type': [contentType],
        }),
      );
    });
  }

  test(
    'streams media into scope-separated directory and reuses disk cache',
    () async {
      stubDownload(validMp4Bytes);

      final first = await service.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat1',
        endpointPath: '/api/course/c1/modules/m1/content/mat1/download',
        fileName: 'lecture1.mp4',
      );
      expect(first.kind, DownloadedMediaKind.video);
      expect(await first.file.exists(), isTrue);
      expect(
        first.file.path.replaceAll('\\', '/'),
        contains('/greyboard_previews/user_1/c1/content/mat1.mp4'),
      );

      final second = await service.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat1',
        endpointPath: '/api/course/c1/modules/m1/content/mat1/download',
        fileName: 'lecture1.mp4',
      );
      expect(second.file.path, first.file.path);
      verify(
        () => dio.download(
          any(),
          any(),
          options: any(named: 'options'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
          deleteOnError: any(named: 'deleteOnError'),
        ),
      ).called(1);
    },
  );

  test('cleans up .part file on invalid magic signature', () async {
    stubDownload('<html>not a video</html>'.codeUnits);

    await expectLater(
      service.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.announcements,
        itemId: 'att1',
        endpointPath: '/download',
        fileName: 'bad.mp4',
      ),
      throwsA(isA<ServerException>()),
    );

    final previewRoot = Directory('${tempDir.path}/greyboard_previews/user_1');
    final leftover = previewRoot.existsSync()
        ? previewRoot.listSync(recursive: true).whereType<File>().toList()
        : <File>[];
    expect(leftover, isEmpty);
  });

  test('403 or 400 CourseDeleted stream triggers CourseCacheSecurityPurger.purgeCourse', () async {
    await storage.getUserBox(StorageKeys.coursesBox)!.put('c1', '{"id":"c1"}');

    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
        deleteOnError: any(named: 'deleteOnError'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/download'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/download'),
          statusCode: 400,
          data: ResponseBody.fromBytes(
            Uint8List.fromList(utf8.encode('{"code":"COURSE_DELETED"}')),
            400,
          ),
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      service.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat1',
        endpointPath: '/download',
        fileName: 'lecture.mp4',
      ),
      throwsA(isA<CourseAccessRevokedException>()),
    );
    expect(
      storage.getUserBox(StorageKeys.coursesBox)!.containsKey('c1'),
      isFalse,
    );
  });

  test('non-revocation stream 403 (DEVICE_LOCKED / PROTECTED_CLIENT_REQUIRED) does NOT purge caches', () async {
    await storage.getUserBox(StorageKeys.coursesBox)!.put('c1', '{}');
    when(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
        deleteOnError: any(named: 'deleteOnError'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/download'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/download'),
          statusCode: 403,
          data: ResponseBody.fromBytes(
            Uint8List.fromList(
              utf8.encode(
                '{"message":"This course is locked to the device registered when you joined."}',
              ),
            ),
            403,
          ),
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      service.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat1',
        endpointPath: '/download',
        fileName: 'lecture.mp4',
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseForbiddenClassifier.deviceLockedCode,
        ),
      ),
    );
    expect(
      storage.getUserBox(StorageKeys.coursesBox)!.containsKey('c1'),
      isTrue,
    );
  });

  test('enforces disk LRU budget across scopes and persists/clears playback position', () async {
    stubDownload(validMp4Bytes);
    final f1 = await service.loadMediaFile(
      courseId: 'c1',
      scope: MediaPreviewScope.content,
      itemId: 'm1',
      endpointPath: '/d1',
      fileName: 'a.mp4',
    );
    await f1.file.setLastModified(DateTime(2026, 1, 1));

    stubDownload(validMp3Bytes, contentType: 'audio/mpeg');
    final f2 = await service.loadMediaFile(
      courseId: 'c1',
      scope: MediaPreviewScope.announcements,
      itemId: 'a1',
      endpointPath: '/d2',
      fileName: 'b.mp3',
    );
    await f2.file.setLastModified(DateTime(2026, 1, 2));

    // Adding a 3rd file pushes total bytes & count over budget (maxFiles: 2, maxTotalBytes: 40).
    stubDownload(validMp4Bytes);
    final f3 = await service.loadMediaFile(
      courseId: 'c1',
      scope: MediaPreviewScope.content,
      itemId: 'm2',
      endpointPath: '/d3',
      fileName: 'c.mp4',
    );

    expect(await f1.file.exists(), isFalse);
    expect(await f3.file.exists(), isTrue);

    // Saved playback position & completion clearing (>= 97% or final 3s).
    await service.savePlaybackPosition(
      courseId: 'c1',
      scope: MediaPreviewScope.content,
      itemId: 'm2',
      position: const Duration(seconds: 42),
      duration: const Duration(minutes: 5),
    );
    expect(
      service.getSavedPositionMsSync(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'm2',
      ),
      42000,
    );

    await service.savePlaybackPosition(
      courseId: 'c1',
      scope: MediaPreviewScope.content,
      itemId: 'm2',
      position: const Duration(seconds: 298),
      duration: const Duration(minutes: 5),
    );
    expect(
      service.getSavedPositionMsSync(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'm2',
      ),
      isNull,
    );
  });

  test('loadMediaFile decrypts from IOfflineVaultReader into ephemeral preview file with zero HTTP calls', () async {
    final vaultReader = _MockMediaVaultReader();
    final mp4Bytes = Uint8List.fromList([
      0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // ftyp
      0x6D, 0x70, 0x34, 0x32, 0x00, 0x00, 0x00, 0x00,
    ]);

    when(() => vaultReader.hasItem(courseId: 'c1', itemId: 'vid_off'))
        .thenAnswer((_) async => true);
    when(
      () => vaultReader.decryptToFile(
        courseId: 'c1',
        itemId: 'vid_off',
        destinationFile: any(named: 'destinationFile'),
        onProgress: any(named: 'onProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((invocation) async {
      final dest = invocation.namedArguments[#destinationFile] as File;
      await dest.writeAsBytes(mp4Bytes);
      return dest;
    });

    final offlineMediaService = SecureMediaPreviewService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      vaultReader: vaultReader,
      tempDirectoryProvider: () async => tempDir,
    );

    final loaded = await offlineMediaService.loadMediaFile(
      courseId: 'c1',
      scope: MediaPreviewScope.content,
      itemId: 'vid_off',
      endpointPath: '/api/dl',
      fileName: 'lecture.mp4',
    );
    expect(loaded.kind, equals(DownloadedMediaKind.video));
    expect(await loaded.file.readAsBytes(), equals(mp4Bytes));
    verifyNever(
      () => dio.download(
        any(),
        any(),
        options: any(named: 'options'),
        deleteOnError: any(named: 'deleteOnError'),
        cancelToken: any(named: 'cancelToken'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
      ),
    );
  });

  group('prepareOnlineVideoStream', () {
    String buildJwtWithExp(int expEpochSeconds) {
      final header = base64Url
          .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
          .replaceAll('=', '');
      final payload = base64Url
          .encode(utf8.encode('{"uid":"user_1","exp":$expEpochSeconds}'))
          .replaceAll('=', '');
      return '$header.$payload.sig';
    }

    test(
      'returns null for <= 25 MB, cached preview, or vaulted offline item',
      () async {
        final resSmall = await service.prepareOnlineVideoStream(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'm1',
          endpointPath: '/api/course/c1/content/m1/download',
          fileName: 'small.mp4',
          fileSizeBytes: MediaLimits.onlineVideoRangeStreamThresholdBytes,
        );
        expect(resSmall, isNull);

        // Cached file short-circuits streaming
        stubDownload(validMp4Bytes);
        await service.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'm_cached',
          endpointPath: '/api/dl',
          fileName: 'cached.mp4',
        );
        final resCached = await service.prepareOnlineVideoStream(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'm_cached',
          endpointPath: '/api/course/c1/content/m_cached/download',
          fileName: 'cached.mp4',
          fileSizeBytes:
              MediaLimits.onlineVideoRangeStreamThresholdBytes + 1024,
        );
        expect(resCached, isNull);

        // Vaulted item short-circuits streaming
        final vaultReader = _MockMediaVaultReader();
        when(() => vaultReader.hasItem(courseId: 'c1', itemId: 'm_vault'))
            .thenAnswer((_) async => true);
        final vaultService = SecureMediaPreviewService(
          apiClient: apiClient,
          storageService: storage,
          securityPurger: purger,
          vaultReader: vaultReader,
          tempDirectoryProvider: () async => tempDir,
        );
        final resVault = await vaultService.prepareOnlineVideoStream(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'm_vault',
          endpointPath: '/api/course/c1/content/m_vault/download',
          fileName: 'vault.mp4',
          fileSizeBytes:
              MediaLimits.onlineVideoRangeStreamThresholdBytes + 1024,
        );
        expect(resVault, isNull);
        await vaultService.dispose();
      },
    );

    test('returns authenticated MediaStreamTarget with Bearer + X-Device-Id for > 25 MB uncached video and refreshes near-expired JWT', () async {
      final tokenStorage = _MockTokenStorage();
      when(() => apiClient.tokenStorage).thenReturn(tokenStorage);
      when(() => apiClient.deviceIdProvider).thenReturn(() => 'dev-xyz');
      when(() => apiClient.devicePlatformProvider)
          .thenReturn(() => 'FlutterAndroid');
      when(() => apiClient.deviceNameProvider)
          .thenReturn(() => 'Google Pixel 9');
      when(() => dio.options)
          .thenReturn(BaseOptions(baseUrl: 'https://api.greyboard.test'));

      final futureExp =
          DateTime.now()
              .toUtc()
              .add(const Duration(minutes: 10))
              .millisecondsSinceEpoch ~/
          1000;
      final validJwt = buildJwtWithExp(futureExp);
      when(() => tokenStorage.getAccessToken())
          .thenAnswer((_) async => validJwt);

      final target = await service.prepareOnlineVideoStream(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'm_big',
        endpointPath: '/api/course/c1/content/m_big/download?mode=view',
        fileName: 'big.mp4',
        fileSizeBytes: MediaLimits.onlineVideoRangeStreamThresholdBytes + 1,
      );
      expect(target, isNotNull);
      expect(
        target!.uri.toString(),
        'https://api.greyboard.test/api/course/c1/content/m_big/download?mode=view',
      );
      expect(target.headers['Authorization'], 'Bearer $validJwt');
      expect(target.headers['X-Device-Id'], 'dev-xyz');
      expect(target.headers[ApiConstants.greyboardDeviceIdHeader], 'dev-xyz');
      expect(
        target.headers[ApiConstants.greyboardClientHeader],
        'FlutterAndroid',
      );
      expect(
        target.headers[ApiConstants.greyboardDeviceNameHeader],
        'Google Pixel 9',
      );

      // Near-expired token triggers Range: bytes=0-0 pre-flight probe & re-reads refreshed JWT
      final nearExp =
          DateTime.now()
              .toUtc()
              .add(const Duration(seconds: 10))
              .millisecondsSinceEpoch ~/
          1000;
      final staleJwt = buildJwtWithExp(nearExp);
      var tokenCalls = 0;
      when(() => tokenStorage.getAccessToken()).thenAnswer((_) async {
        tokenCalls++;
        return tokenCalls == 1 ? staleJwt : validJwt;
      });
      when(
        () => dio.get<List<int>>(
          '/api/course/c1/content/m_big2/download',
          cancelToken: any(named: 'cancelToken'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          requestOptions: RequestOptions(
            path: '/api/course/c1/content/m_big2/download',
          ),
          statusCode: 206,
          data: const [0],
        ),
      );

      final refreshedTarget = await service.prepareOnlineVideoStream(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'm_big2',
        endpointPath: '/api/course/c1/content/m_big2/download',
        fileName: 'big2.mp4',
        fileSizeBytes: MediaLimits.onlineVideoRangeStreamThresholdBytes + 1,
      );
      expect(refreshedTarget!.headers['Authorization'], 'Bearer $validJwt');
      verify(
        () => dio.get<List<int>>(
          '/api/course/c1/content/m_big2/download',
          cancelToken: any(named: 'cancelToken'),
          options: any(named: 'options'),
        ),
      ).called(1);
    });
  });
}

class _MockTokenStorage extends Mock implements ITokenStorage {}

class _MockMediaVaultReader extends Mock implements IOfflineVaultReader {}
