import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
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
}

class _MockMediaVaultReader extends Mock implements IOfflineVaultReader {}
