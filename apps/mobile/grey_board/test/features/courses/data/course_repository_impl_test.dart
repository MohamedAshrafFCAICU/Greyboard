import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/models/paginated_result.dart';
import 'package:grey_board/core/network/optional/multipart_upload_helper.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:grey_board/features/courses/data/datasources/course_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_summary_model.dart';
import 'package:grey_board/features/courses/data/models/create_course_result_model.dart';
import 'package:grey_board/features/courses/data/models/join_course_result_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_input.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRemoteDataSource extends Mock
    implements ICourseRemoteDataSource {}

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
  late CourseLocalDataSourceImpl localDataSource;
  late _MockCourseRemoteDataSource remoteDataSource;
  late CourseRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const CreateCourseInput(courseName: 'Fallback'));
    registerFallbackValue(const JoinCourseInput(generatedCode: 'CODE1234'));
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_course_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_course_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_course_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    await storage.initEncryption(
      _InMemorySecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_a');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
    localDataSource = CourseLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockCourseRemoteDataSource();
    repository = CourseRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
    );
  });

  tearDown(() async {
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  CourseSummaryModel makeModel(
    String id,
    String name, {
    bool isArchived = false,
  }) {
    return CourseSummaryModel(
      courseId: id,
      courseName: name,
      courseCode: 'CS-$id',
      description: 'Description for $name',
      coverImageUrl: '/uploads/courses/Default Covers/Default Image1.png',
      numberOfStudentsEnrolled: 12,
      creatorName: 'Dr. Ali',
      userRole: CourseUserRole.student,
      enrollmentDate: DateTime.utc(2026, 1, 10),
      isArchived: isArchived,
    );
  }

  test('Rule 10 hydration + synchronous _inFlight deduplication makes only 1 remote call', () async {
    final completer = Completer<List<CourseSummaryModel>>();
    when(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => completer.future);

    final f1 = repository.getEnrolledCourses();
    final f2 = repository.getEnrolledCourses();

    completer.complete([makeModel('c1', 'Algorithms')]);
    final r1 = await f1;
    final r2 = await f2;

    expect(r1.isRight(), isTrue);
    expect(r2.isRight(), isTrue);
    verify(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // Subsequent call returns cached data without network call
    final r3 = await repository.getEnrolledCourses();
    expect(r3.getOrElse(() => []).single.courseId, equals('c1'));
    verifyNoMoreInteractions(remoteDataSource);

    // Independent 0ms sync read works for active without affecting archived
    expect(repository.getCachedEnrolledSync()!.items.length, equals(1));
    expect(repository.getCachedArchivedSync(), isNull);
  });

  test('search-safe guard: non-empty search NEVER overwrites Hive or purges cached courses', () async {
    await localDataSource.replaceEnrolledCourses([
      makeModel('c1', 'Algorithms'),
      makeModel('c2', 'Databases'),
    ]);
    final sep = Platform.pathSeparator;
    final c2Preview = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_a${sep}c2',
    )..createSync(recursive: true);

    when(
      () => remoteDataSource.getEnrolledCourses(
        search: 'Algo',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => [makeModel('c1', 'Algorithms')]);

    final res = await repository.getEnrolledCourses(search: 'Algo');

    expect(res.getOrElse(() => []).map((e) => e.courseId), equals(['c1']));
    // c2 MUST still exist in Hive and on disk!
    expect(
      localDataSource.getCachedEnrolled().map((m) => m.courseId),
      containsAll(['c1', 'c2']),
    );
    expect(await c2Preview.exists(), isTrue);
  });

  test('unfiltered refresh diffs removed courses and purges Hive + preview + vault dirs', () async {
    await localDataSource.replaceEnrolledCourses([
      makeModel('c1', 'Algorithms'),
      makeModel('c_unenrolled', 'Old Course'),
    ]);
    final sep = Platform.pathSeparator;
    final kickedPreview = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_a${sep}c_unenrolled',
    )..createSync(recursive: true);
    final kickedVault = Directory(
      '${supportDir.path}${sep}greyboard_vault${sep}user_a${sep}c_unenrolled',
    )..createSync(recursive: true);

    when(
      () => remoteDataSource.getEnrolledCourses(
        search: null,
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => [makeModel('c1', 'Algorithms')]);

    final res = await repository.getEnrolledCourses(forceRefresh: true);
    expect(res.getOrElse(() => []).map((e) => e.courseId), equals(['c1']));
    expect(
      localDataSource.getCachedEnrolled().map((m) => m.courseId),
      equals(['c1']),
    );
    expect(await kickedPreview.exists(), isFalse);
    expect(await kickedVault.exists(), isFalse);
  });

  test('cross-user abort guard discards response if activeUserId changes mid-flight', () async {
    final completer = Completer<List<CourseSummaryModel>>();
    when(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => completer.future);

    final pending = repository.getEnrolledCourses();
    await storage.switchUser('user_b');
    repository.resetHydration();
    completer.complete([makeModel('c_stale', 'Stale')]);

    final result = await pending;
    expect(result.isLeft(), isTrue);
    expect(localDataSource.getCachedEnrolled(), isEmpty);
  });

  test(
    'getPublicCourses stays strictly online-only without touching Hive',
    () async {
      when(
        () => remoteDataSource.getPublicCourses(
          search: any(named: 'search'),
          pageIndex: 1,
          pageSize: 10,
          isArabic: any(named: 'isArabic'),
        ),
      ).thenAnswer(
        (_) async => PaginatedResult<CourseSummaryModel>(
          items: [makeModel('pub_1', 'Public AI')],
          pageIndex: 1,
          pageSize: 10,
          totalCount: 1,
          totalPages: 1,
          hasPreviousPage: false,
          hasNextPage: false,
        ),
      );

      final result = await repository.getPublicCourses(
        pageIndex: 1,
        pageSize: 10,
      );
      expect(result.isRight(), isTrue);
      expect(localDataSource.getCachedEnrolled(), isEmpty);
      expect(localDataSource.getCachedArchived(), isEmpty);
    },
  );

  test('joinCourse maps StudentIdRequiredException, EntryCodeRequiredException, and STUDENT_ID_TAKEN cleanly', () async {
    when(() => remoteDataSource.joinCourse(any())).thenThrow(
      const StudentIdRequiredException(
        'This course requires you to enter your student ID.',
      ),
    );

    final reqResult = await repository.joinCourse(
      const JoinCourseInput(courseId: 'c1'),
    );
    expect(
      reqResult.fold((l) => l, (_) => null),
      isA<StudentIdRequiredFailure>(),
    );

    when(() => remoteDataSource.joinCourse(any())).thenThrow(
      const EntryCodeRequiredException(
        'Please use the course code to join this course.',
      ),
    );

    final entryCodeResult = await repository.joinCourse(
      const JoinCourseInput(courseId: 'c1'),
    );
    expect(
      entryCodeResult.fold((l) => l, (_) => null),
      isA<EntryCodeRequiredFailure>(),
    );

    when(() => remoteDataSource.joinCourse(any())).thenThrow(
      const ServerException(
        'The provided student ID is already in use by another student in this course.',
        statusCode: 422,
        errorCode: CourseRemoteDataSourceImpl.studentIdTakenErrorCode,
        validationErrors: {
          'studentIdInCourse': [
            'The provided student ID is already in use by another student in this course.',
          ],
        },
      ),
    );

    final takenResult = await repository.joinCourse(
      const JoinCourseInput(courseId: 'c1', studentIdInCourse: '20210001'),
    );
    final failure = takenResult.fold((l) => l, (_) => null);
    expect(failure, isA<ValidationFailure>());
    expect(
      (failure as ValidationFailure).fieldErrors?['studentIdInCourse'],
      isNotEmpty,
    );
  });

  test('joinCourse enrolled triggers background enrolled refresh and createCourse maps MediaValidationFailure', () async {
    when(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => [makeModel('c_new', 'New Course')]);

    when(() => remoteDataSource.joinCourse(any())).thenAnswer(
      (_) async => const JoinCourseResultModel(
        courseId: 'c_new',
        courseName: 'New Course',
        status: JoinCourseStatus.enrolled,
      ),
    );

    final joinRes = await repository.joinCourse(
      const JoinCourseInput(generatedCode: 'ABCD1234'),
    );
    expect(joinRes.isRight(), isTrue);

    when(() => remoteDataSource.createCourse(any())).thenThrow(
      const MediaValidationFailure(MediaValidationErrorCode.fileTooLarge),
    );
    final createRes = await repository.createCourse(
      const CreateCourseInput(courseName: 'Test'),
    );
    final mediaFailure = createRes.fold((l) => l, (_) => null);
    expect(mediaFailure, isA<MediaInputFailure>());
    expect(
      (mediaFailure as MediaInputFailure).code,
      equals(MediaInputErrorCode.fileTooLarge),
    );

    when(() => remoteDataSource.createCourse(any())).thenAnswer(
      (_) async => const CreateCourseResultModel(
        courseId: 'c_created',
        courseName: 'Created',
        generatedCode: 'XYZ98765',
      ),
    );
    final okCreate = await repository.createCourse(
      const CreateCourseInput(courseName: 'Created'),
    );
    expect(okCreate.isRight(), isTrue);
  });
}
