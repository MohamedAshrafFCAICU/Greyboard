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
import 'package:grey_board/features/courses/data/models/course_detail_model.dart';
import 'package:grey_board/features/courses/data/models/course_summary_model.dart';
import 'package:grey_board/features/courses/data/models/create_course_result_model.dart';
import 'package:grey_board/features/courses/data/models/join_course_result_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_summary.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_input.dart';
import 'package:grey_board/features/courses/domain/entities/delete_course_options.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:grey_board/features/courses/domain/entities/update_course_input.dart';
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
    registerFallbackValue(
      const UpdateCourseInput(courseId: 'c1', courseName: 'Fallback'),
    );
    registerFallbackValue(const DeleteCourseOptions(deleteCourse: true));
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_course_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_course_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_course_repo_sup_');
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

  test('getCourseDetail Rule 10 dedup, archived detection, and 403/404 CourseAccessRevokedFailure purge', () async {
    await localDataSource.replaceArchivedCourses([
      makeModel('c_arch', 'Archived Course', isArchived: true),
    ]);
    final detailCompleter = Completer<CourseDetailModel>();
    when(
      () => remoteDataSource.getCourseById(
        'c_arch',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => detailCompleter.future);

    final f1 = repository.getCourseDetail('c_arch');
    final f2 = repository.getCourseDetail('c_arch');
    detailCompleter.complete(
      const CourseDetailModel(
        courseId: 'c_arch',
        courseName: 'Archived Course',
        generatedCode: 'ARCH01',
        numberOfStudentsEnrolled: 12,
        allowWaitlist: false,
        visibility: CourseVisibility.private,
        userRole: CourseUserRole.student,
      ),
    );
    final res1 = await f1;
    final res2 = await f2;
    expect(res1.isRight(), isTrue);
    expect(res2.isRight(), isTrue);
    expect(res1.getOrElse(() => throw StateError('')).isArchived, isTrue);
    verify(
      () => remoteDataSource.getCourseById(
        'c_arch',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // 0ms sync read hits course_details_box
    expect(
      repository.getCachedCourseDetailSync('c_arch')?.courseName,
      'Archived Course',
    );

    // Revocation triggers full purge & CourseAccessRevokedFailure
    await localDataSource.replaceEnrolledCourses([
      makeModel('c_kicked', 'Kicked'),
    ]);
    final sep = Platform.pathSeparator;
    final previewDir = Directory(
      '${tempDir.path}${sep}greyboard_previews${sep}user_a${sep}c_kicked',
    )..createSync(recursive: true);

    final removedIds = <String>[];
    final sub = repository.courseRemovedEvents.listen(removedIds.add);
    addTearDown(sub.cancel);

    when(
      () => remoteDataSource.getCourseById(
        'c_kicked',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenThrow(const CourseAccessRevokedException('Forbidden', 403));

    final revokedRes = await repository.getCourseDetail('c_kicked');
    expect(
      revokedRes.fold((l) => l, (_) => null),
      isA<CourseAccessRevokedFailure>(),
    );
    expect(localDataSource.getCachedEnrolled(), isEmpty);
    expect(await previewDir.exists(), isFalse);
    expect(removedIds, contains('c_kicked'));
  });

  test('updateCourse patches summary list and deleteCourse handles courseDeleted true vs false', () async {
    await localDataSource.replaceEnrolledCourses([makeModel('c1', 'Old Name')]);
    when(
      () => remoteDataSource.updateCourse(
        any(),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'New Name',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 15,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
        idGenType: StudentIdGenerationType.auto,
      ),
    );

    final updated = await repository.updateCourse(
      const UpdateCourseInput(
        courseId: 'c1',
        courseName: 'New Name',
        idGenType: StudentIdGenerationType.auto,
      ),
    );
    expect(updated.isRight(), isTrue);
    expect(localDataSource.getCachedEnrolled().single.courseName, 'New Name');
    expect(
      localDataSource.getKnownIdGenTypeSync('c1'),
      equals(StudentIdGenerationType.auto),
    );

    // Partial delete (courseDeleted: false) optimistically patches student count
    // to 0 BEFORE background safety GET completes, and fires only 1 GET.
    await localDataSource.saveCourseDetail(
      const CourseDetailModel(
        courseId: 'c1',
        courseName: 'New Name',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 15,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
        idGenType: StudentIdGenerationType.auto,
      ),
    );
    final detailStreamEvents = <CourseDetail>[];
    final enrolledStreamEvents = <List<CourseSummary>>[];
    final detailSub = repository.courseDetailUpdates.listen(
      detailStreamEvents.add,
    );
    final enrolledSub = repository.enrolledCoursesUpdates.listen(
      enrolledStreamEvents.add,
    );
    addTearDown(() async {
      await detailSub.cancel();
      await enrolledSub.cancel();
    });

    final safetyGetCompleter = Completer<CourseDetailModel>();
    when(
      () => remoteDataSource.deleteCourse('c1', any()),
    ).thenAnswer((_) async => const DeleteCourseResult(courseDeleted: false));
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => safetyGetCompleter.future);

    final partialRes = await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deletePeople: true),
    );
    expect(
      partialRes.getOrElse(() => throw StateError('')).courseDeleted,
      isFalse,
    );

    // 0ms optimistic patch applied before safety GET completes
    expect(
      repository.getCachedCourseDetailSync('c1')?.numberOfStudentsEnrolled,
      0,
    );
    expect(
      localDataSource.getCachedEnrolled().single.numberOfStudentsEnrolled,
      0,
    );
    await Future<void>.delayed(Duration.zero);
    expect(detailStreamEvents.last.numberOfStudentsEnrolled, 0);
    expect(enrolledStreamEvents.last.single.numberOfStudentsEnrolled, 0);

    final postSafetyDetail = repository.courseDetailUpdates.first;
    safetyGetCompleter.complete(
      const CourseDetailModel(
        courseId: 'c1',
        courseName: 'New Name',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 0,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );
    await postSafetyDetail;
    await Future<void>.delayed(Duration.zero);
    verify(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // Concurrent forceRefresh: true calls coalesce to 1 network GET
    final coalescedCompleter = Completer<CourseDetailModel>();
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => coalescedCompleter.future);
    final f1 = repository.getCourseDetail('c1', forceRefresh: true);
    final f2 = repository.getCourseDetail('c1', forceRefresh: true);
    coalescedCompleter.complete(
      const CourseDetailModel(
        courseId: 'c1',
        courseName: 'New Name',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 0,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );
    await Future.wait([f1, f2]);
    verify(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // Full delete (courseDeleted: true) purges cache
    when(() => remoteDataSource.deleteCourse('c1', any()))
        .thenAnswer((_) async => const DeleteCourseResult(courseDeleted: true));
    final fullRes = await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deleteCourse: true),
    );
    expect(fullRes.getOrElse(() => throw StateError('')).courseDeleted, isTrue);
    expect(localDataSource.getCachedEnrolled(), isEmpty);
  });

  test('concurrent forceRefresh: true calls to getEnrolledCourses coalesce to 1 GET', () async {
    final completer = Completer<List<CourseSummaryModel>>();
    when(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => completer.future);

    final f1 = repository.getEnrolledCourses(forceRefresh: true);
    final f2 = repository.getEnrolledCourses(forceRefresh: true);
    final f3 = repository.getEnrolledCourses();
    completer.complete([makeModel('c1', 'Coalesced Course')]);

    final results = await Future.wait([f1, f2, f3]);
    for (final res in results) {
      expect(res.isRight(), isTrue);
    }
    verify(
      () => remoteDataSource.getEnrolledCourses(
        search: any(named: 'search'),
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);
  });

  test('syncCourseStudentCount patches detail + summary boxes and deletePeople purges course_people_box', () async {
    storage.registerUserBox(StorageKeys.coursePeopleBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_a');

    await localDataSource.replaceEnrolledCourses([makeModel('c1', 'Systems')]);
    await localDataSource.saveCourseDetail(
      const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Systems',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 5,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );
    await storage
        .getUserBox(StorageKeys.coursePeopleBox)!
        .put('c1', '{"_schemaVersion":1,"courseId":"c1","numberOfStudents":5}');

    final emittedDetails = <CourseDetail>[];
    final sub = repository.courseDetailUpdates.listen(emittedDetails.add);
    addTearDown(sub.cancel);

    await repository.syncCourseStudentCount('c1', 7);
    await Future<void>.delayed(Duration.zero);

    expect(
      localDataSource.getCachedCourseDetailSync('c1')?.numberOfStudentsEnrolled,
      7,
    );
    expect(
      localDataSource.getCachedEnrolled().first.numberOfStudentsEnrolled,
      7,
    );
    expect(emittedDetails.last.numberOfStudentsEnrolled, 7);

    when(
      () => remoteDataSource.deleteCourse('c1', any()),
    ).thenAnswer((_) async => const DeleteCourseResult(courseDeleted: false));
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Systems',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 0,
        allowWaitlist: true,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );

    await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deletePeople: true),
    );
    expect(
      storage.getUserBox(StorageKeys.coursePeopleBox)!.containsKey('c1'),
      isFalse,
    );
    expect(
      localDataSource.getCachedCourseDetailSync('c1')?.numberOfStudentsEnrolled,
      0,
    );
  });

  test('deleteCourse with deleteAttendance purges course_attendance_box without removing course', () async {
    storage.registerUserBox(StorageKeys.courseAttendanceBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_a');

    await localDataSource.replaceEnrolledCourses([makeModel('c1', 'Systems')]);
    await storage
        .getUserBox(StorageKeys.courseAttendanceBox)!
        .put('c1', '{"_schemaVersion":1,"courseId":"c1","topics":[]}');

    when(
      () => remoteDataSource.deleteCourse('c1', any()),
    ).thenAnswer((_) async => const DeleteCourseResult(courseDeleted: false));
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Systems',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 5,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );

    final res = await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deleteAttendance: true),
    );
    expect(res.getOrElse(() => throw StateError('')).courseDeleted, isFalse);
    expect(
      storage.getUserBox(StorageKeys.courseAttendanceBox)!.containsKey('c1'),
      isFalse,
    );
    expect(localDataSource.getCachedEnrolled(), hasLength(1));
  });

  test('deleteCourse with deleteCalendar purges course_calendar_box without removing course', () async {
    storage.registerUserBox(StorageKeys.courseCalendarBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_a');

    await localDataSource.replaceEnrolledCourses([makeModel('c1', 'Systems')]);
    await storage
        .getUserBox(StorageKeys.courseCalendarBox)!
        .put('c1', '{"_schemaVersion":1,"items":[]}');

    when(
      () => remoteDataSource.deleteCourse('c1', any()),
    ).thenAnswer((_) async => const DeleteCourseResult(courseDeleted: false));
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Systems',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 5,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );

    final res = await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deleteCalendar: true),
    );
    expect(res.getOrElse(() => throw StateError('')).courseDeleted, isFalse);
    expect(
      storage.getUserBox(StorageKeys.courseCalendarBox)!.containsKey('c1'),
      isFalse,
    );
    expect(localDataSource.getCachedEnrolled(), hasLength(1));
  });

  test('deleteCourse with deleteClasswork purges assignments_box and invalidates calendar & grades when deleteCalendar/deleteGrades are false', () async {
    storage.registerUserBox(StorageKeys.assignmentsBox);
    storage.registerUserBox(StorageKeys.courseGradesBox);
    await storage.closeUserBoxes();
    await storage.openUserBoxes('user_a');

    await localDataSource.replaceEnrolledCourses([makeModel('c1', 'Systems')]);
    await storage
        .getUserBox(StorageKeys.assignmentsBox)!
        .put('c1', '{"_schemaVersion":1,"assignments":[]}');
    await storage
        .getUserBox(StorageKeys.courseGradesBox)!
        .put('c1', '{"_schemaVersion":1,"courseId":"c1"}');

    final invalidatedCalendarIds = <String>[];
    final invalidatedGradesIds = <String>[];
    final sub = purger.calendarInvalidatedEvents.listen(
      invalidatedCalendarIds.add,
    );
    final gradesSub = purger.gradesInvalidatedEvents.listen(
      invalidatedGradesIds.add,
    );
    addTearDown(() async {
      await sub.cancel();
      await gradesSub.cancel();
    });

    when(
      () => remoteDataSource.deleteCourse('c1', any()),
    ).thenAnswer((_) async => const DeleteCourseResult(courseDeleted: false));
    when(
      () => remoteDataSource.getCourseById(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Systems',
        generatedCode: 'CODE1234',
        numberOfStudentsEnrolled: 5,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
      ),
    );

    final res = await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deleteClasswork: true),
    );
    await Future<void>.delayed(Duration.zero);

    expect(res.getOrElse(() => throw StateError('')).courseDeleted, isFalse);
    expect(
      storage.getUserBox(StorageKeys.assignmentsBox)!.containsKey('c1'),
      isFalse,
    );
    expect(invalidatedCalendarIds, equals(['c1']));
    expect(invalidatedGradesIds, equals(['c1']));
    expect(localDataSource.getCachedEnrolled(), hasLength(1));

    await repository.deleteCourse(
      'c1',
      const DeleteCourseOptions(deleteGrades: true),
    );
    expect(
      storage.getUserBox(StorageKeys.courseGradesBox)!.containsKey('c1'),
      isFalse,
    );
  });

  test('archiveCourse and unarchiveCourse move caches atomically without purging details, broadcast streams, handle CREATOR_ONLY, and self-heal 422', () async {
    await localDataSource.replaceEnrolledCourses([
      makeModel('c1', 'Operating Systems'),
    ]);
    await localDataSource.saveCourseDetail(
      const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Operating Systems',
        generatedCode: 'OS2026',
        numberOfStudentsEnrolled: 40,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
        allowDeviceDownload: true,
      ),
    );

    final enrolledEmissions = <List<CourseSummary>>[];
    final archivedEmissions = <List<CourseSummary>>[];
    final detailEmissions = <CourseDetail>[];
    final s1 = repository.enrolledCoursesUpdates.listen(enrolledEmissions.add);
    final s2 = repository.archivedCoursesUpdates.listen(archivedEmissions.add);
    final s3 = repository.courseDetailUpdates.listen(detailEmissions.add);
    addTearDown(() async {
      await s1.cancel();
      await s2.cancel();
      await s3.cancel();
    });

    when(() => remoteDataSource.archiveCourse('c1')).thenAnswer(
      (_) async => const CourseDetailModel(
        courseId: 'c1',
        courseName: 'Operating Systems',
        generatedCode: 'OS2026',
        numberOfStudentsEnrolled: 40,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.creator,
        allowDeviceDownload: true,
        isArchived: true,
      ),
    );
    final archRes = await repository.archiveCourse('c1');
    await Future<void>.delayed(Duration.zero);

    expect(archRes.isRight(), isTrue);
    expect(localDataSource.getCachedEnrolled(), isEmpty);
    expect(localDataSource.getCachedArchived().single.courseId, 'c1');
    expect(
      localDataSource.getCachedArchived().single.allowDeviceDownload,
      isTrue,
    );
    expect(repository.getCachedCourseDetailSync('c1')?.isArchived, isTrue);
    expect(enrolledEmissions.last, isEmpty);
    expect(archivedEmissions.last.single.courseId, 'c1');
    expect(detailEmissions.last.isArchived, isTrue);

    // CREATOR_ONLY must not purge caches
    when(() => remoteDataSource.unarchiveCourse('c1')).thenThrow(
      const ServerException(
        'Creator only',
        statusCode: 403,
        errorCode: 'CREATOR_ONLY',
      ),
    );
    final forbiddenRes = await repository.unarchiveCourse('c1');
    expect(forbiddenRes.isLeft(), isTrue);
    expect(localDataSource.getCachedArchived().single.courseId, 'c1');
    expect(repository.getCachedCourseDetailSync('c1'), isNotNull);

    // 422 CourseAlreadyActive self-heals local archive state cleanly
    when(() => remoteDataSource.unarchiveCourse('c1')).thenThrow(
      const ServerException(
        'Already active',
        statusCode: 422,
        errorCode: 'COURSE_ALREADY_ACTIVE',
      ),
    );
    final selfHealed = await repository.unarchiveCourse('c1');
    expect(selfHealed.isLeft(), isTrue);
    expect(localDataSource.getCachedArchived(), isEmpty);
    expect(localDataSource.getCachedEnrolled().single.courseId, 'c1');
    expect(repository.getCachedCourseDetailSync('c1')?.isArchived, isFalse);
  });
}
