import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_grades_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_grades_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_gradebook_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_grades_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_gradebook.dart';
import 'package:grey_board/features/courses/domain/entities/course_grades_inputs.dart';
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

class _MockRemoteDataSource extends Mock
    implements ICourseGradesRemoteDataSource {}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late CourseGradesLocalDataSourceImpl local;
  late _MockRemoteDataSource remote;
  late CourseGradesRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(
      const AssignStudentGradeInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        studentUserId: 'u1',
        score: 10,
      ),
    );
    registerFallbackValue(
      const UpdateGradeItemTotalPointsInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        totalPoints: 20,
      ),
    );
    registerFallbackValue(
      const ReorderGradeItemsInput(courseId: 'c1', items: []),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_grades_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_grades_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_grades_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.courseGradesBox);
    await storage.initEncryption(
      _InMemorySecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('inst1');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
    local = CourseGradesLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remote = _MockRemoteDataSource();
    repo = CourseGradesRepositoryImpl(
      localDataSource: local,
      remoteDataSource: remote,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    repo.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  CourseGradebookBundleModel makeBundle({bool isStudentView = false}) {
    return const CourseGradebookBundleModel(
      courseId: 'c1',
      isStudentView: false,
      totalMaxPoints: 30,
      gradeItems: [
        GradeItemModel(
          gradeItemId: 'gi1',
          name: 'Quiz 1',
          totalPoints: 10,
          orderIndex: 0,
          type: GradeItemType.quiz,
        ),
        GradeItemModel(
          gradeItemId: 'gi2',
          name: 'HW 1',
          totalPoints: 20,
          orderIndex: 1,
          type: GradeItemType.assignment,
        ),
      ],
      students: [
        StudentGradeRowModel(
          studentUserId: 'u1',
          studentIdInCourse: 'S001',
          fullName: 'Salma Hassan',
          grades: {'gi1': 8, 'gi2': 16},
          totalScore: 24,
          totalPercentage: 80,
        ),
      ],
    ).let(
      (b) => CourseGradebookBundleModel(
        courseId: b.courseId,
        isStudentView: isStudentView,
        gradeItems: b.gradeItems,
        students: b.students,
        totalMaxPoints: b.totalMaxPoints,
      ),
    );
  }

  test('enforces Rule 10, _inFlight coalescing, 0ms sync seeding, and isStudentView guard', () async {
    final completer = Completer<CourseGradebookBundleModel>();
    when(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).thenAnswer((_) => completer.future);

    final f1 = repo.getCourseGradebook('c1', isStudentView: false);
    final f2 = repo.getCourseGradebook('c1', isStudentView: false);
    completer.complete(makeBundle());
    await Future.wait([f1, f2]);

    verify(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).called(1);

    // Second call uses Rule 10 cache with 0 HTTP calls.
    final cachedRes = await repo.getCourseGradebook('c1', isStudentView: false);
    expect(cachedRes.isRight(), isTrue);
    verifyNoMoreInteractions(remote);

    // Sync seed matches instructor view and rejects student view mismatch.
    expect(
      repo
          .getCachedGradebookSync('c1', isStudentView: false)
          ?.snapshot
          .badgeCount,
      2,
    );
    expect(repo.getCachedGradebookSync('c1', isStudentView: true), isNull);
  });

  test('in-place patches assignStudentGrade, updateTotalPoints (proportional rescale), and reorderGradeItems', () async {
    when(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).thenAnswer((_) async => makeBundle());
    await repo.getCourseGradebook('c1', isStudentView: false);

    when(() => remote.assignStudentGrade(any())).thenAnswer((_) async {});
    final assignRes = await repo.assignStudentGrade(
      const AssignStudentGradeInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        studentUserId: 'u1',
        score: 10,
      ),
    );
    final afterAssign = assignRes.getOrElse(() => throw StateError(''));
    expect(afterAssign.students.single.grades['gi1'], 10);
    expect(afterAssign.students.single.totalScore, 26);

    // Scale gi1 from 10 -> 20: student score 10 -> 20, totalMax 30 -> 40, total 36/40 (90%)
    when(() => remote.updateTotalPoints(any())).thenAnswer((_) async {});
    final ptsRes = await repo.updateTotalPoints(
      const UpdateGradeItemTotalPointsInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        totalPoints: 20,
      ),
    );
    final afterPts = ptsRes.getOrElse(() => throw StateError(''));
    expect(afterPts.totalMaxPoints, 40);
    expect(afterPts.students.single.grades['gi1'], 20);
    expect(afterPts.students.single.totalScore, 36);
    expect(afterPts.students.single.totalPercentage, 90);

    when(() => remote.reorderGradeItems(any())).thenAnswer((_) async {});
    final reorderRes = await repo.reorderGradeItems(
      const ReorderGradeItemsInput(
        courseId: 'c1',
        items: [
          GradeItemOrderInput(gradeItemId: 'gi2', orderIndex: 0),
          GradeItemOrderInput(gradeItemId: 'gi1', orderIndex: 1),
        ],
      ),
    );
    final afterReorder = reorderRes.getOrElse(() => throw StateError(''));
    expect(
      afterReorder.gradeItems.map((e) => e.gradeItemId).toList(),
      equals(['gi2', 'gi1']),
    );
  });

  test('clears Rule 10 hydration lazily on gradesInvalidatedEvents and purges on gradesPurgedEvents / 403 revocation', () async {
    when(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).thenAnswer((_) async => makeBundle());
    await repo.getCourseGradebook('c1', isStudentView: false);

    // Lazy invalidation clears Rule 10 flag without an eager GET.
    purger.notifyCourseGradesInvalidated('c1');
    await Future<void>.delayed(Duration.zero);
    verify(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).called(1);

    // Next visit triggers fresh GET.
    await repo.getCourseGradebook('c1', isStudentView: false);
    verify(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).called(1);

    // Selective grades purge clears Hive box.
    await purger.purgeCourseGrades('c1');
    await Future<void>.delayed(Duration.zero);
    expect(repo.getCachedGradebookSync('c1', isStudentView: false), isNull);

    // CourseAccessRevokedException triggers CourseAccessRevokedFailure.
    when(
      () => remote.getGradebook(
        'c1',
        isStudentView: false,
        currentUserId: 'inst1',
      ),
    ).thenThrow(const CourseAccessRevokedException('Revoked', 403));
    final revokedRes = await repo.getCourseGradebook(
      'c1',
      isStudentView: false,
    );
    expect(
      revokedRes.fold((f) => f, (_) => null),
      isA<CourseAccessRevokedFailure>(),
    );
  });
}

extension<T> on T {
  R let<R>(R Function(T) block) => block(this);
}
