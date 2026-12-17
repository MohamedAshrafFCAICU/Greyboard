import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/offline_vault_reader.dart';
import 'package:grey_board/core/services/secure_attachment_service.dart';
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
  late SecureAttachmentService service;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_sec_att_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_sec_att_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_sec_att_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.pdfReaderStateBox);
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

    service = SecureAttachmentService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      maxEntries: 2,
      maxTotalBytes: 20,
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

  test(
    'loads valid PDF bytes via Dio, validates %PDF, and serves from LRU cache',
    () async {
      final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]);
      when(
        () => dio.get<List<int>>(
          any(),
          options: any(named: 'options'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          requestOptions: RequestOptions(path: '/download'),
          statusCode: 200,
          data: pdfBytes,
          headers: Headers.fromMap({
            'content-type': ['application/pdf'],
          }),
        ),
      );

      final first = await service.loadAttachmentBytes(
        courseId: 'c1',
        endpointPath:
            '/api/course/c1/announcements/a1/attachments/att1/download',
        attachmentId: 'att1',
        fileName: 'slides.pdf',
      );
      expect(first.kind, DownloadedAttachmentKind.pdf);
      expect(first.bytes, pdfBytes);

      final second = await service.loadAttachmentBytes(
        courseId: 'c1',
        endpointPath:
            '/api/course/c1/announcements/a1/attachments/att1/download',
        attachmentId: 'att1',
        fileName: 'slides.pdf',
      );
      expect(second.bytes, pdfBytes);
      verify(
        () => dio.get<List<int>>(
          any(),
          options: any(named: 'options'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
    },
  );

  test('rejects disguised HTML error payload with ServerException', () async {
    when(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer(
      (_) async => Response<List<int>>(
        requestOptions: RequestOptions(path: '/download'),
        statusCode: 200,
        data: '<html>Not allowed</html>'.codeUnits,
      ),
    );

    await expectLater(
      () => service.loadAttachmentBytes(
        courseId: 'c1',
        endpointPath: '/download',
        attachmentId: 'att_html',
        fileName: 'slides.pdf',
      ),
      throwsA(isA<ServerException>()),
    );
    expect(
      service.getCachedSync(courseId: 'c1', attachmentId: 'att_html'),
      isNull,
    );
  });

  test('403/404 triggers CourseCacheSecurityPurger.purgeCourse and throws CourseAccessRevokedException', () async {
    final annBox = storage.getUserBox(StorageKeys.announcementsBox)!;
    await annBox.put('c1', '{"_schemaVersion":1,"items":[]}');

    final req = RequestOptions(path: '/download');
    when(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 403,
          data: {'message': 'Forbidden'},
        ),
      ),
    );

    await expectLater(
      () => service.loadAttachmentBytes(
        courseId: 'c1',
        endpointPath: '/download',
        attachmentId: 'att1',
        fileName: 'slides.pdf',
      ),
      throwsA(isA<CourseAccessRevokedException>()),
    );
    expect(annBox.containsKey('c1'), isFalse);
  });

  test('evicts LRU entries when maxEntries or maxTotalBytes exceeded and wipes on clearAll', () async {
    final p1 = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 1, 2, 3, 4]);
    final p2 = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 5, 6, 7, 8]);
    final p3 = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 9, 10, 11, 12]);

    var call = 0;
    when(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) async {
      call++;
      final data = switch (call) {
        1 => p1,
        2 => p2,
        _ => p3,
      };
      return Response<List<int>>(
        requestOptions: RequestOptions(path: '/download'),
        statusCode: 200,
        data: data,
      );
    });

    await service.loadAttachmentBytes(
      courseId: 'c1',
      endpointPath: '/1',
      attachmentId: 'a1',
      fileName: '1.pdf',
    );
    await service.loadAttachmentBytes(
      courseId: 'c1',
      endpointPath: '/2',
      attachmentId: 'a2',
      fileName: '2.pdf',
    );
    await service.loadAttachmentBytes(
      courseId: 'c1',
      endpointPath: '/3',
      attachmentId: 'a3',
      fileName: '3.pdf',
    );

    expect(service.getCachedSync(courseId: 'c1', attachmentId: 'a1'), isNull);
    expect(
      service.getCachedSync(courseId: 'c1', attachmentId: 'a2'),
      isNotNull,
    );
    expect(
      service.getCachedSync(courseId: 'c1', attachmentId: 'a3'),
      isNotNull,
    );

    service.clearAll();
    expect(service.getCachedSync(courseId: 'c1', attachmentId: 'a2'), isNull);
    expect(service.getCachedSync(courseId: 'c1', attachmentId: 'a3'), isNull);
  });

  test(
    'persists last-read PDF page per course+attachment and evicts via purger',
    () async {
      expect(
        service.getSavedPdfPageSync(courseId: 'c1', attachmentId: 'att1'),
        isNull,
      );

      await service.savePdfPage(courseId: 'c1', attachmentId: 'att1', page: 7);
      await service.savePdfPage(courseId: 'c2', attachmentId: 'att9', page: 3);
      // Ignores invalid page < 1
      await service.savePdfPage(courseId: 'c1', attachmentId: 'att1', page: 0);

      expect(
        service.getSavedPdfPageSync(courseId: 'c1', attachmentId: 'att1'),
        equals(7),
      );
      expect(
        service.getSavedPdfPageSync(courseId: 'c2', attachmentId: 'att9'),
        equals(3),
      );

      await purger.purgeCourseAnnouncements('c1');
      expect(
        service.getSavedPdfPageSync(courseId: 'c1', attachmentId: 'att1'),
        isNull,
      );
      expect(
        service.getSavedPdfPageSync(courseId: 'c2', attachmentId: 'att9'),
        equals(3),
      );

      await purger.purgeCourse('c2');
      expect(
        service.getSavedPdfPageSync(courseId: 'c2', attachmentId: 'att9'),
        isNull,
      );
    },
  );

  test('loadAttachmentBytes returns decrypted vault bytes offline with zero HTTP calls', () async {
    final vaultReader = _MockOfflineVaultReader();
    final pdfPayload = Uint8List.fromList([
      0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37, // %PDF-1.7
      0x0A, 0x25,
    ]);
    when(() => vaultReader.hasItem(courseId: 'c1', itemId: 'att_off'))
        .thenAnswer((_) async => true);
    when(
      () => vaultReader.readDecryptedBytes(courseId: 'c1', itemId: 'att_off'),
    ).thenAnswer((_) async => pdfPayload);

    final offlineService = SecureAttachmentService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      vaultReader: vaultReader,
    );

    final loaded = await offlineService.loadAttachmentBytes(
      courseId: 'c1',
      endpointPath:
          '/api/course/c1/announcements/a1/attachments/att_off/download',
      attachmentId: 'att_off',
      fileName: 'syllabus.pdf',
    );
    expect(loaded.kind, equals(DownloadedAttachmentKind.pdf));
    expect(loaded.bytes, equals(pdfPayload));
    verifyNever(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    );
  });

  test('non-revocation 403 (DEVICE_LOCKED / DOWNLOAD_DISABLED) preserves caches and throws ServerException', () async {
    final annBox = storage.getUserBox(StorageKeys.announcementsBox)!;
    await annBox.put('c1', '{"_schemaVersion":1,"items":[]}');

    final req = RequestOptions(path: '/download');
    when(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 403,
          data: {
            'message': 'This course is locked to the device registered when you joined.',
          },
        ),
      ),
    );

    await expectLater(
      () => service.loadAttachmentBytes(
        courseId: 'c1',
        endpointPath: '/download',
        attachmentId: 'att_locked',
        fileName: 'slides.pdf',
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseForbiddenClassifier.deviceLockedCode,
        ),
      ),
    );
    expect(annBox.containsKey('c1'), isTrue);
  });

  test('downloadBytesForDeviceExport downloads bytes and maps DOWNLOAD_DISABLED 403 cleanly', () async {
    final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]);
    when(
      () => dio.get<List<int>>(
        '/api/course/c1/modules/m1/content/mat1/download?mode=download',
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer(
      (_) async => Response<List<int>>(
        requestOptions: RequestOptions(path: '/download'),
        statusCode: 200,
        data: pdfBytes,
      ),
    );

    final exported = await service.downloadBytesForDeviceExport(
      courseId: 'c1',
      endpointPath:
          '/api/course/c1/modules/m1/content/mat1/download?mode=download',
    );
    expect(exported, equals(pdfBytes));

    when(
      () => dio.get<List<int>>(
        '/api/course/c1/modules/m1/content/mat2/download?mode=download',
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/download'),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/download'),
          statusCode: 403,
          data: {
            'message':
                'Downloading this file has been disabled by the instructor.',
          },
        ),
      ),
    );

    await expectLater(
      () => service.downloadBytesForDeviceExport(
        courseId: 'c1',
        endpointPath:
            '/api/course/c1/modules/m1/content/mat2/download?mode=download',
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseForbiddenClassifier.downloadDisabledCode,
        ),
      ),
    );
  });

  test('loadAttachmentBytes resolves assignment brief attachment from .gbenc vault offline by attachmentId', () async {
    final vaultReader = _MockOfflineVaultReader();
    final pdfPayload = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]);
    when(() => vaultReader.hasItem(courseId: 'c1', itemId: 'asgn_att_1'))
        .thenAnswer((_) async => true);
    when(
      () =>
          vaultReader.readDecryptedBytes(courseId: 'c1', itemId: 'asgn_att_1'),
    ).thenAnswer((_) async => pdfPayload);

    final offlineService = SecureAttachmentService(
      apiClient: apiClient,
      storageService: storage,
      securityPurger: purger,
      vaultReader: vaultReader,
    );

    final loaded = await offlineService.loadAttachmentBytes(
      courseId: 'c1',
      endpointPath:
          '/api/course/c1/assignments/a1/attachments/asgn_att_1/download',
      attachmentId: 'asgn_att_1',
      fileName: 'assignment_brief.pdf',
    );
    expect(loaded.kind, equals(DownloadedAttachmentKind.pdf));
    expect(loaded.bytes, equals(pdfPayload));
    verifyNever(
      () => dio.get<List<int>>(
        any(),
        options: any(named: 'options'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    );
  });
}

class _MockOfflineVaultReader extends Mock implements IOfflineVaultReader {}
