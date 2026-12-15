import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_attendance_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_attendance_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_attendance_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_attendance_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance_inputs.dart';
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
    implements ICourseAttendanceRemoteDataSource {}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late CourseAttendanceLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late CourseAttendanceRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      const GenerateAttendanceQrInput(
        courseId: 'c1',
        topicName: 'Lec 1',
        durationInMinutes: 10,
      ),
    );
    registerFallbackValue(
      const AddStudentAttendanceInput(
        courseId: 'c1',
        attendanceId: 'a1',
        studentIdInCourse: 'S1',
      ),
    );
    registerFallbackValue(
      const RemoveAttendanceScanInput(
        courseId: 'c1',
        attendanceId: 'a1',
        scanId: 's1',
      ),
    );
    registerFallbackValue(
      const DeleteAttendanceTopicInput(courseId: 'c1', attendanceId: 'a1'),
    );
    registerFallbackValue(
      const ScanAttendanceCodeInput(courseId: 'c1', code: 'ABCD2345'),
    );
    registerFallbackValue(
      const PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a1'),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_att_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_att_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_att_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.courseAttendanceBox);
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
    localDataSource = CourseAttendanceLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemoteDataSource();
    repository = CourseAttendanceRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    repository.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  test(
    'Rule 10 + _inFlightLoads coalescing + role-safe 0ms sync cache',
    () async {
      final completer = Completer<List<AttendanceTopicModel>>();
      when(() => remoteDataSource.getAllAttendances('c1'))
          .thenAnswer((_) => completer.future);

      final f1 = repository.getCourseAttendance('c1', isStudentView: false);
      final f2 = repository.getCourseAttendance('c1', isStudentView: false);

      completer.complete([
        const AttendanceTopicModel(
          id: 'a1',
          topicName: 'Lecture 1',
          totalNumberOfAttendedStudents: 0,
          totalPoints: 5,
        ),
      ]);

      final results = await Future.wait([f1, f2]);
      expect(results[0].isRight(), isTrue);
      expect(results[1].isRight(), isTrue);
      verify(() => remoteDataSource.getAllAttendances('c1')).called(1);

      // Role-safe 0ms cache: instructor hit, student mismatch -> null
      final instructorSeed = repository.getCachedAttendanceSync(
        'c1',
        isStudentView: false,
      );
      expect(instructorSeed?.snapshot.topics.single.id, 'a1');
      expect(
        repository.getCachedAttendanceSync('c1', isStudentView: true),
        isNull,
      );

      // Subsequent hydrated call returns cache without hitting remote
      final r3 = await repository.getCourseAttendance(
        'c1',
        isStudentView: false,
      );
      expect(r3.isRight(), isTrue);
      verifyNoMoreInteractions(remoteDataSource);
    },
  );

  test('generateQrCode deduplicates existing topic, stores zero QR in Hive, and patches removeScan/deleteTopic in place', () async {
    when(() => remoteDataSource.getAllAttendances('c1')).thenAnswer(
      (_) async => [
        const AttendanceTopicModel(
          id: 'a1',
          topicName: 'Lecture 1',
          totalNumberOfAttendedStudents: 1,
          totalPoints: 5,
          scans: [
            AttendanceScanModel(
              scanId: 's1',
              studentUserId: 'u1',
              studentIdInCourse: 'S1',
              studentFullName: 'Omar Ali',
            ),
          ],
        ),
      ],
    );
    await repository.getCourseAttendance('c1', isStudentView: false);

    // Re-issue QR for existing topic a1 -> no duplicate topic
    when(() => remoteDataSource.generateQrCode(any())).thenAnswer(
      (_) async => GeneratedAttendanceQrModel(
        qrCodeId: 'qr1',
        generatedCode: 'ABCD2345',
        expiresAtUtc: DateTime.utc(2026, 12, 15, 19, 0),
        durationInMinutes: 15,
        attendanceId: 'a1',
        topicName: 'Lecture 1',
      ),
    );
    final genExisting = await repository.generateQrCode(
      const GenerateAttendanceQrInput(
        courseId: 'c1',
        topicName: 'Lecture 1',
        durationInMinutes: 15,
      ),
    );
    expect(genExisting.isRight(), isTrue);
    expect(
      localDataSource.getCachedAttendance('c1', isStudentView: false)!.topics,
      hasLength(1),
    );

    // Generate QR for brand-new topic a2 -> prepends cleanly; generatedCode NOT in Hive
    when(() => remoteDataSource.generateQrCode(any())).thenAnswer(
      (_) async => GeneratedAttendanceQrModel(
        qrCodeId: 'qr2',
        generatedCode: 'WXYZ6789',
        expiresAtUtc: DateTime.utc(2026, 12, 15, 19, 30),
        durationInMinutes: 15,
        attendanceId: 'a2',
        topicName: 'Lecture 2',
      ),
    );
    await repository.generateQrCode(
      const GenerateAttendanceQrInput(
        courseId: 'c1',
        topicName: 'Lecture 2',
        durationInMinutes: 15,
        points: 3,
      ),
    );
    final rawBoxValue = storage
        .getUserBox(StorageKeys.courseAttendanceBox)!
        .get('c1')!;
    expect(rawBoxValue.contains('WXYZ6789'), isFalse);
    expect(
      localDataSource.getCachedAttendance('c1', isStudentView: false)!.topics,
      hasLength(2),
    );

    // Remove scan patches in-place
    when(() => remoteDataSource.removeScan(any())).thenAnswer((_) async {});
    final afterRemove = await repository.removeScan(
      const RemoveAttendanceScanInput(
        courseId: 'c1',
        attendanceId: 'a1',
        scanId: 's1',
      ),
    );
    final topic1 = afterRemove
        .getOrElse(() => throw StateError(''))
        .topics
        .firstWhere((t) => t.id == 'a1');
    expect(topic1.scans, isEmpty);
    expect(topic1.totalNumberOfAttendedStudents, 0);

    // Delete topic patches in-place
    when(() => remoteDataSource.deleteTopic(any())).thenAnswer((_) async {});
    final afterDelete = await repository.deleteTopic(
      const DeleteAttendanceTopicInput(courseId: 'c1', attendanceId: 'a1'),
    );
    expect(
      afterDelete.getOrElse(() => throw StateError('')).topics.map((t) => t.id),
      equals(['a2']),
    );
  });

  test('CourseAccessRevokedException purges course cache and returns CourseAccessRevokedFailure', () async {
    await storage
        .getUserBox(StorageKeys.courseAttendanceBox)!
        .put('c1', '{"_schemaVersion":1,"courseId":"c1","topics":[]}');

    when(() => remoteDataSource.getAllAttendances('c1'))
        .thenThrow(const CourseAccessRevokedException('Access revoked', 403));

    final res = await repository.getCourseAttendance(
      'c1',
      isStudentView: false,
    );
    expect(res.isLeft(), isTrue);
    expect(res.fold((l) => l, (_) => null), isA<CourseAccessRevokedFailure>());
    expect(
      storage.getUserBox(StorageKeys.courseAttendanceBox)!.containsKey('c1'),
      isFalse,
    );
  });

  test('publishGrades patches isPublished in Hive, defaults legacy cache to false, and self-heals on ALREADY_PUBLISHED', () async {
    // Legacy Hive entry lacking isPublished defaults safely to false
    await storage
        .getUserBox(StorageKeys.courseAttendanceBox)!
        .put(
          'c1',
          '{"_schemaVersion":1,"courseId":"c1","isStudentView":false,"topics":[{"id":"a1","topicName":"L1","totalNumberOfAttendedStudents":1,"totalPoints":5.0,"scans":[]},{"id":"a2","topicName":"L2","totalNumberOfAttendedStudents":0,"totalPoints":5.0,"scans":[]}]}',
        );
    final seeded = localDataSource.getCachedAttendance(
      'c1',
      isStudentView: false,
    )!;
    expect(seeded.topics[0].isPublished, isFalse);

    when(() => remoteDataSource.publishGrades(any())).thenAnswer((_) async {});
    final res1 = await repository.publishGrades(
      const PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a1'),
    );
    expect(res1.isRight(), isTrue);
    final afterPublish = localDataSource.getCachedAttendance(
      'c1',
      isStudentView: false,
    )!;
    expect(afterPublish.topics[0].isPublished, isTrue);
    expect(afterPublish.topics[1].isPublished, isFalse);

    // Stale cache encountering ALREADY_PUBLISHED self-heals isPublished: true
    when(() => remoteDataSource.publishGrades(any())).thenThrow(
      const ServerException(
        'Already published',
        statusCode: 422,
        errorCode: CourseAttendanceRemoteDataSourceImpl.alreadyPublishedCode,
      ),
    );
    final res2 = await repository.publishGrades(
      const PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a2'),
    );
    expect(res2.isLeft(), isTrue);
    final healed = localDataSource.getCachedAttendance(
      'c1',
      isStudentView: false,
    )!;
    expect(healed.topics[1].isPublished, isTrue);
  });
}
