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
import 'package:grey_board/features/courses/data/datasources/course_people_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_people_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_member_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_people_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_member.dart';
import 'package:grey_board/features/courses/domain/entities/course_people_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock
    implements ICoursePeopleRemoteDataSource {}

class _MockCourseRepository extends Mock implements ICourseRepository {}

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
  late CoursePeopleLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late _MockCourseRepository courseRepository;
  late CoursePeopleRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(EnrollmentResponseChoice.accept);
    registerFallbackValue(CoursePeopleAction.remove);
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_people_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_people_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_people_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.coursePeopleBox);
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
    localDataSource = CoursePeopleLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemoteDataSource();
    courseRepository = _MockCourseRepository();
    when(() => courseRepository.syncCourseStudentCount(any(), any()))
        .thenAnswer((_) async {});

    repository = CoursePeopleRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      courseRepository: courseRepository,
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

  CourseMemberModel makeMember(
    String id,
    String first,
    CourseMemberRole role, {
    String? studentId,
    bool hasBoundDevice = false,
    String? boundDeviceName,
    String? boundDevicePlatform,
    DateTime? deviceBoundAt,
  }) {
    return CourseMemberModel(
      userId: id,
      firstName: first,
      lastName: 'User',
      email: '$id@fcai.edu',
      studentIdInCourse: studentId,
      role: role,
      hasBoundDevice: hasBoundDevice,
      boundDeviceName: boundDeviceName,
      boundDevicePlatform: boundDevicePlatform,
      deviceBoundAt: deviceBoundAt,
    );
  }

  WaitingListRequestModel makePending(String id, String first, {String? sid}) {
    return WaitingListRequestModel(
      userId: id,
      firstName: first,
      lastName: 'Pending',
      email: '$id@fcai.edu',
      studentIdInCourse: sid,
      requestedAt: DateTime.utc(2026, 10, 1),
    );
  }

  test(
    'Rule 10 hydration, _inFlightLoads dedup, and 0ms sync cache seed',
    () async {
      final completer = Completer<CourseEnrollmentsPayloadModel>();
      when(() => remoteDataSource.getCourseEnrollments('c1'))
          .thenAnswer((_) => completer.future);
      when(() => remoteDataSource.getWaitingList('c1'))
          .thenAnswer((_) async => [makePending('w1', 'Zaid', sid: '2026100')]);

      final f1 = repository.getCoursePeople('c1', allowWaitlist: true);
      final f2 = repository.getCoursePeople('c1', allowWaitlist: true);
      completer.complete(
        CourseEnrollmentsPayloadModel(
          numberOfStudents: 1,
          enrollments: [
            makeMember('i1', 'Ada', CourseMemberRole.instructor),
            makeMember(
              's1',
              'Omar',
              CourseMemberRole.student,
              studentId: '101',
            ),
          ],
        ),
      );

      final results = await Future.wait([f1, f2]);
      expect(results[0].isRight(), isTrue);
      expect(results[1].isRight(), isTrue);
      verify(() => remoteDataSource.getCourseEnrollments('c1')).called(1);
      verify(() => remoteDataSource.getWaitingList('c1')).called(1);
      verify(() => courseRepository.syncCourseStudentCount('c1', 1)).called(1);

      // Subsequent call without forceRefresh hits cache (0 network calls).
      final cachedRes = await repository.getCoursePeople(
        'c1',
        allowWaitlist: true,
      );
      expect(cachedRes.isRight(), isTrue);
      verifyNoMoreInteractions(remoteDataSource);

      // 0ms sync seed matches persisted snapshot.
      final seed = repository.getCachedPeopleSync('c1');
      expect(seed, isNotNull);
      expect(seed!.isHydrated, isTrue);
      expect(seed.snapshot.instructors, hasLength(1));
      expect(seed.snapshot.students, hasLength(1));
      expect(seed.snapshot.pendingRequests, hasLength(1));
    },
  );

  test('single accept with Manual idGenType patches cache in-place with zero extra GET', () async {
    await localDataSource.saveSnapshot(
      CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 1,
        students: [
          makeMember('s1', 'Omar', CourseMemberRole.student, studentId: '101'),
        ],
        pendingRequests: [makePending('w1', 'Nour', sid: '2026200')],
      ),
      markHydrated: true,
    );
    when(
      () => remoteDataSource.respondToEnrollment(
        courseId: 'c1',
        userId: 'w1',
        response: EnrollmentResponseChoice.accept,
      ),
    ).thenAnswer((_) async {});

    final res = await repository.respondToEnrollment(
      RespondToEnrollmentInput(
        courseId: 'c1',
        userId: 'w1',
        response: EnrollmentResponseChoice.accept,
        idGenType: StudentIdGenerationType.manual,
        pendingRequest: makePending('w1', 'Nour', sid: '2026200'),
      ),
    );

    final snap = res.getOrElse(() => throw StateError('expected Right'));
    expect(snap.numberOfStudents, 2);
    expect(snap.pendingRequests, isEmpty);
    expect(snap.students.map((s) => s.userId), contains('w1'));
    verifyNever(() => remoteDataSource.getCourseEnrollments(any()));
    verify(() => courseRepository.syncCourseStudentCount('c1', 2)).called(1);
  });

  test('single accept with null or Auto idGenType performs 1 targeted GET /enrollments', () async {
    final pending = makePending('w1', 'Nour');
    await localDataSource.saveSnapshot(
      CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 1,
        pendingRequests: [pending],
      ),
      markHydrated: true,
    );
    when(
      () => remoteDataSource.respondToEnrollment(
        courseId: 'c1',
        userId: 'w1',
        response: EnrollmentResponseChoice.accept,
      ),
    ).thenAnswer((_) async {});
    when(() => remoteDataSource.getCourseEnrollments('c1')).thenAnswer(
      (_) async => CourseEnrollmentsPayloadModel(
        numberOfStudents: 2,
        enrollments: [
          makeMember('w1', 'Nour', CourseMemberRole.student, studentId: '42'),
        ],
      ),
    );

    final res = await repository.respondToEnrollment(
      RespondToEnrollmentInput(
        courseId: 'c1',
        userId: 'w1',
        response: EnrollmentResponseChoice.accept,
        idGenType: null,
        pendingRequest: pending,
      ),
    );

    final snap = res.getOrElse(() => throw StateError('expected Right'));
    expect(snap.numberOfStudents, 2);
    expect(snap.students.single.studentIdInCourse, '42');
    verify(() => remoteDataSource.getCourseEnrollments('c1')).called(1);
    verifyNever(() => remoteDataSource.getWaitingList(any()));
  });

  test('manageEnrollment updates student count accurately on promote and student vs instructor removal', () async {
    await localDataSource.saveSnapshot(
      CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 2,
        instructors: [makeMember('i1', 'Ada', CourseMemberRole.instructor)],
        students: [
          makeMember('s1', 'Omar', CourseMemberRole.student),
          makeMember('s2', 'Lina', CourseMemberRole.student),
        ],
      ),
      markHydrated: true,
    );
    when(
      () => remoteDataSource.manageEnrollment(
        courseId: 'c1',
        userId: any(named: 'userId'),
        action: any(named: 'action'),
      ),
    ).thenAnswer((_) async {});

    // Promote s1 -> Instructor decrements student count from 2 -> 1
    final promoteRes = await repository.manageEnrollment(
      const ManageEnrollmentInput(
        courseId: 'c1',
        userId: 's1',
        action: CoursePeopleAction.assignInstructor,
      ),
    );
    final afterPromote = promoteRes.getOrElse(() => throw StateError(''));
    expect(afterPromote.numberOfStudents, 1);
    expect(
      afterPromote.instructors.map((i) => i.userId),
      containsAll(['i1', 's1']),
    );
    expect(afterPromote.students.map((s) => s.userId), equals(['s2']));
    verify(() => courseRepository.syncCourseStudentCount('c1', 1)).called(1);

    // Remove Instructor i1 leaves student count unchanged at 1
    final removeInstructorRes = await repository.manageEnrollment(
      const ManageEnrollmentInput(
        courseId: 'c1',
        userId: 'i1',
        action: CoursePeopleAction.remove,
      ),
    );
    final afterRemoveInst = removeInstructorRes.getOrElse(
      () => throw StateError(''),
    );
    expect(afterRemoveInst.numberOfStudents, 1);
    expect(afterRemoveInst.instructors.map((i) => i.userId), equals(['s1']));
    verifyNever(() => courseRepository.syncCourseStudentCount('c1', 0));

    // Remove Student s2 decrements student count from 1 -> 0
    final removeStudentRes = await repository.manageEnrollment(
      const ManageEnrollmentInput(
        courseId: 'c1',
        userId: 's2',
        action: CoursePeopleAction.remove,
      ),
    );
    final afterRemoveStudent = removeStudentRes.getOrElse(
      () => throw StateError(''),
    );
    expect(afterRemoveStudent.numberOfStudents, 0);
    expect(afterRemoveStudent.students, isEmpty);
    verify(() => courseRepository.syncCourseStudentCount('c1', 0)).called(1);
  });

  test('CourseAccessRevokedException purges cache and returns CourseAccessRevokedFailure', () async {
    when(() => remoteDataSource.getCourseEnrollments('c1'))
        .thenThrow(const CourseAccessRevokedException('Forbidden', 403));

    final res = await repository.getCoursePeople('c1');
    expect(res.isLeft(), isTrue);
    res.fold(
      (f) => expect(f, isA<CourseAccessRevokedFailure>()),
      (_) => fail('Expected Left'),
    );
  });

  test('resetStudentDevice patches cached student device binding at 0ms and DEVICE_LOCKED keeps cache', () async {
    await localDataSource.saveSnapshot(
      CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 1,
        instructors: const [],
        students: [
          makeMember(
            's1',
            'Omar',
            CourseMemberRole.student,
            hasBoundDevice: true,
            boundDeviceName: 'Pixel 9',
            boundDevicePlatform: 'FlutterAndroid',
            deviceBoundAt: DateTime.utc(2026, 12, 1),
          ),
        ],
      ),
      markHydrated: true,
    );

    when(
      () => remoteDataSource.resetStudentDevice(
        courseId: 'c1',
        studentUserId: 's1',
      ),
    ).thenAnswer((_) async {});

    final resetRes = await repository.resetStudentDevice(
      courseId: 'c1',
      studentUserId: 's1',
    );
    expect(resetRes.isRight(), isTrue);
    final updatedStudent = resetRes
        .getOrElse(() => throw StateError(''))
        .students
        .single;
    expect(updatedStudent.hasBoundDevice, isFalse);
    expect(updatedStudent.boundDeviceName, isNull);
    expect(updatedStudent.boundDevicePlatform, isNull);
    expect(updatedStudent.deviceBoundAt, isNull);
    expect(
      repository
          .getCachedPeopleSync('c1')!
          .snapshot
          .students
          .single
          .hasBoundDevice,
      isFalse,
    );

    when(() => remoteDataSource.getCourseEnrollments('c1')).thenThrow(
      const ServerException(
        'Locked to device.',
        statusCode: 403,
        errorCode: CourseForbiddenClassifier.deviceLockedCode,
      ),
    );
    final locked = await repository.getCoursePeople('c1');
    expect(locked.isLeft(), isTrue);
    expect(
      storage.getUserBox(StorageKeys.coursePeopleBox)!.containsKey('c1'),
      isTrue,
    );
  });
}
