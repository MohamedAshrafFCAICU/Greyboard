import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_content_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_content_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_material_model.dart';
import 'package:grey_board/features/courses/data/models/material_module_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_content_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_content_inputs.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ICourseContentRemoteDataSource {}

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
  late CourseContentLocalDataSourceImpl localDataSource;
  late _MockRemote remoteDataSource;
  late CourseContentRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const CreateModuleInput(courseId: 'c1', name: 'M'));
    registerFallbackValue(
      const UpdateModuleInput(courseId: 'c1', moduleId: 'm1', name: 'M'),
    );
    registerFallbackValue(
      const ReorderModulesInput(courseId: 'c1', moduleIds: ['m1']),
    );
    registerFallbackValue(
      const ReorderMaterialsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialIds: ['mat1'],
      ),
    );
    registerFallbackValue(
      const UpdateMaterialRestrictionsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialId: 'mat1',
        isDownloadable: false,
        isScreenProtected: false,
      ),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_content_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_content_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_content_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.announcementCommentsBox);
    storage.registerUserBox(StorageKeys.courseContentBox);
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
    localDataSource = CourseContentLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemote();
    repository = CourseContentRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  MaterialModuleModel sampleModule({
    String id = 'm1',
    String name = 'Week 1',
    int orderIndex = 1,
    List<CourseMaterialModel> materials = const [],
  }) => MaterialModuleModel(
    moduleId: id,
    courseId: 'c1',
    name: name,
    description: 'Intro',
    orderIndex: orderIndex,
    createdOn: DateTime.utc(2026, 12, 10, 10),
    materials: materials,
  );

  CourseMaterialModel sampleMaterial({String id = 'mat1', int order = 1}) =>
      CourseMaterialModel(
        id: id,
        moduleId: 'm1',
        fileName: 'notes.pdf',
        filePath: '/uploads/notes.pdf',
        fileExtension: '.pdf',
        fileSize: 1024,
        orderIndex: order,
        createdOn: DateTime.utc(2026, 12, 10, 10),
      );

  test(
    'Rule 10 + _inFlightLoads coalescing + 0ms sync cache seeding',
    () async {
      final completer = Completer<List<MaterialModuleModel>>();
      when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
          .thenAnswer((_) => completer.future);

      final f1 = repository.getModulesWithContent('c1');
      final f2 = repository.getModulesWithContent('c1');
      verify(
        () => remoteDataSource.getModulesWithContent('c1', isArabic: false),
      ).called(1);

      completer.complete([
        sampleModule(materials: [sampleMaterial()]),
      ]);

      final results = await Future.wait([f1, f2]);
      expect(results[0].isRight(), isTrue);
      expect(results[1].isRight(), isTrue);

      final syncSnap = repository.getCachedContentSync('c1');
      expect(syncSnap, isNotNull);
      expect(syncSnap!.items, hasLength(1));
      expect(syncSnap.items.first.materials, hasLength(1));

      // Rule 10: second non-forced call uses cache with zero HTTP calls.
      final cachedRes = await repository.getModulesWithContent('c1');
      expect(cachedRes.isRight(), isTrue);
      verifyNoMoreInteractions(remoteDataSource);
    },
  );

  test('mutations patch course_content_box in-place with zero extra GETs and evict pdf_reader_state_box on delete', () async {
    when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .thenAnswer(
          (_) async => [
            sampleModule(materials: [sampleMaterial()]),
          ],
        );
    await repository.getModulesWithContent('c1');

    final pdfBox = storage.getUserBox(StorageKeys.pdfReaderStateBox)!;
    await pdfBox.put('c1::mat1', '7');

    when(() => remoteDataSource.updateModule(any(), isArabic: false))
        .thenAnswer((_) async => sampleModule(name: 'Week 1 Updated'));
    final updated = await repository.updateModule(
      const UpdateModuleInput(
        courseId: 'c1',
        moduleId: 'm1',
        name: 'Week 1 Updated',
      ),
    );
    expect(updated.isRight(), isTrue);
    expect(
      updated.getOrElse(() => throw StateError('')).materials,
      hasLength(1),
    );

    when(() => remoteDataSource.deleteMaterial('c1', 'm1', 'mat1'))
        .thenAnswer((_) async {});
    final deleted = await repository.deleteMaterial('c1', 'm1', 'mat1');
    expect(deleted.isRight(), isTrue);
    expect(pdfBox.containsKey('c1::mat1'), isFalse);
    expect(
      repository.getCachedContentSync('c1')!.items.first.materials,
      isEmpty,
    );

    // Only the initial GET was ever called.
    verify(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .called(1);
  });

  test(
    'purgeCourseContent evicts course_content_box and emits empty list update',
    () async {
      when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
          .thenAnswer(
            (_) async => [
              sampleModule(materials: [sampleMaterial()]),
            ],
          );
      await repository.getModulesWithContent('c1');
      final pdfBox = storage.getUserBox(StorageKeys.pdfReaderStateBox)!;
      await pdfBox.put('c1::mat1', '4');

      final emitted = <int>[];
      final sub = repository.contentUpdates.listen((u) {
        if (u.courseId == 'c1') emitted.add(u.items.length);
      });

      await purger.purgeCourseContent('c1');
      await Future<void>.delayed(Duration.zero);

      expect(
        storage.getUserBox(StorageKeys.courseContentBox)!.containsKey('c1'),
        isFalse,
      );
      expect(pdfBox.containsKey('c1::mat1'), isFalse);
      expect(emitted, contains(0));
      await sub.cancel();
    },
  );

  test('CourseAccessRevokedException purges course caches and emits courseRemovedEvents', () async {
    when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .thenThrow(const CourseAccessRevokedException('Forbidden', 403));

    final removed = <String>[];
    final sub = repository.courseRemovedEvents.listen(removed.add);

    final result = await repository.getModulesWithContent('c1');
    await Future<void>.delayed(Duration.zero);

    expect(result.isLeft(), isTrue);
    result.fold(
      (f) => expect(f, isA<CourseAccessRevokedFailure>()),
      (_) => fail('Expected Left'),
    );
    expect(removed, equals(['c1']));
    await sub.cancel();
  });

  test('updateMaterialRestrictions patches local cache in-place and DEVICE_LOCKED ServerException does NOT purge', () async {
    when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .thenAnswer(
          (_) async => [
            sampleModule(materials: [sampleMaterial()]),
          ],
        );
    await repository.getModulesWithContent('c1');

    when(() => remoteDataSource.updateMaterialRestrictions(any())).thenAnswer(
      (_) async => CourseMaterialModel(
        id: 'mat1',
        moduleId: 'm1',
        fileName: 'notes.pdf',
        filePath: '/uploads/notes.pdf',
        fileExtension: '.pdf',
        fileSize: 1024,
        orderIndex: 1,
        createdOn: DateTime.utc(2026, 12, 10, 10),
        isDownloadable: true,
        isScreenProtected: true,
      ),
    );

    final updated = await repository.updateMaterialRestrictions(
      const UpdateMaterialRestrictionsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialId: 'mat1',
        isDownloadable: true,
        isScreenProtected: true,
      ),
    );
    expect(updated.isRight(), isTrue);
    final cachedMat = repository
        .getCachedContentSync('c1')!
        .items
        .first
        .materials
        .first;
    expect(cachedMat.isDownloadable, isTrue);
    expect(cachedMat.isScreenProtected, isTrue);
    verify(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .called(1);

    when(() => remoteDataSource.getModulesWithContent('c1', isArabic: false))
        .thenThrow(
          const ServerException(
            'Locked to bound device.',
            statusCode: 403,
            errorCode: CourseForbiddenClassifier.deviceLockedCode,
          ),
        );
    final lockedResult = await repository.getModulesWithContent(
      'c1',
      forceRefresh: true,
    );
    expect(lockedResult.isLeft(), isTrue);
    lockedResult.fold(
      (f) => expect(f, isA<ServerFailure>()),
      (_) => fail('Expected Left'),
    );
    expect(
      storage.getUserBox(StorageKeys.courseContentBox)!.containsKey('c1'),
      isTrue,
    );
  });
}
