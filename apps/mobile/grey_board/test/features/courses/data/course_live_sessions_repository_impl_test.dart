import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_live_sessions_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_live_sessions_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_live_session_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_live_sessions_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock
    implements ICourseLiveSessionsRemoteDataSource {}

void main() {
  late Directory tempDir;
  late StorageService storageService;
  late CourseCacheSecurityPurger purger;
  late CourseLiveSessionsLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late CourseLiveSessionsRepositoryImpl repository;

  final scheduledModel = CourseLiveSessionModel(
    id: 's1',
    courseId: 'c1',
    title: 'Scheduled Lecture',
    roomName: 'Greyboard-c1-111',
    status: LiveSessionStatus.scheduled,
    isStrictProtected: true,
    enableWatermark: true,
    allowStudentRecording: false,
    createdOnUtc: DateTime.utc(2026, 12, 17, 9),
  );

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gb_live_sessions_test_');
    Hive.init(tempDir.path);
    storageService = StorageService();
    storageService.resetForTest();
    storageService.registerUserBox(StorageKeys.liveSessionsBox);
    await storageService.initGlobal(skipInitFlutter: true);
    await storageService.openUserBoxes('user_1');

    purger = CourseCacheSecurityPurger(
      storageService: storageService,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => tempDir,
    );
    localDataSource = CourseLiveSessionsLocalDataSourceImpl(
      storageService: storageService,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemoteDataSource();
    repository = CourseLiveSessionsRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storageService,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await Hive.close();
    storageService.resetForTest();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Rule 10 single-flight coalesces concurrent getLiveSessions and seeds 0ms Hive cache', () async {
    when(() => remoteDataSource.getLiveSessions('c1')).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return [scheduledModel];
    });

    final results = await Future.wait([
      repository.getLiveSessions('c1'),
      repository.getLiveSessions('c1'),
    ]);

    expect(results[0].isRight(), isTrue);
    expect(results[1].isRight(), isTrue);
    verify(() => remoteDataSource.getLiveSessions('c1')).called(1);

    final snapshot = repository.getCachedLiveSessionsSync('c1');
    expect(snapshot, isNotNull);
    expect(snapshot!.isHydrated, isTrue);
    expect(snapshot.sessions.single.id, 's1');

    final secondRead = await repository.getLiveSessions('c1');
    expect(secondRead.isRight(), isTrue);
    verifyNoMoreInteractions(remoteDataSource);
  });

  test('joinLiveSession keeps JWT strictly out of Hive and patches Scheduled -> Live for moderator', () async {
    when(() => remoteDataSource.getLiveSessions('c1'))
        .thenAnswer((_) async => [scheduledModel]);
    await repository.getLiveSessions('c1');

    when(() => remoteDataSource.joinLiveSession('c1', 's1')).thenAnswer(
      (_) async => const JoinLiveSessionInfoModel(
        sessionId: 's1',
        title: 'Scheduled Lecture',
        jitsiDomain: '8x8.vc',
        roomName: 'app/Greyboard-c1-111',
        jwt: 'super-secret-jwt',
        isModerator: true,
        displayName: 'Dr. Ali',
        email: 'ali@fcai.edu',
        isStrictProtected: true,
        enableWatermark: false,
        allowStudentRecording: true,
        watermarkText: '',
      ),
    );

    final updates = <List<CourseLiveSession>>[];
    final sub = repository.liveSessionsUpdates.listen((u) {
      if (u.courseId == 'c1') updates.add(u.sessions);
    });
    addTearDown(sub.cancel);

    final joinRes = await repository.joinLiveSession('c1', 's1');
    expect(joinRes.isRight(), isTrue);
    await Future<void>.delayed(Duration.zero);

    final rawBoxValue = storageService
        .getUserBox(StorageKeys.liveSessionsBox)!
        .get('c1');
    expect(rawBoxValue, isNotNull);
    expect(rawBoxValue, isNot(contains('super-secret-jwt')));

    final cached = repository.getCachedLiveSessionsSync('c1');
    expect(cached!.sessions.single.status, LiveSessionStatus.live);
    expect(updates.last.single.status, LiveSessionStatus.live);
  });

  test('getViolations stays Tier-1 RAM-only and clears on CourseCacheSecurityPurger purge', () async {
    when(() => remoteDataSource.getViolations('c1', 's1')).thenAnswer(
      (_) async => [
        LiveSessionViolationModel(
          id: 'v1',
          liveSessionId: 's1',
          userId: 'u2',
          userFullName: 'Student One',
          violationType: LiveSessionViolationType.screenCaptureAttempt,
          details: 'Captured',
          clientPlatform: 'FlutteriOS',
          occurredAtUtc: DateTime.utc(2026, 12, 17, 11),
        ),
      ],
    );

    final first = await repository.getViolations('c1', 's1');
    expect(first.isRight(), isTrue);
    expect(repository.getCachedViolationsSync('c1', 's1'), hasLength(1));
    expect(
      storageService.getUserBox(StorageKeys.liveSessionsBox)!.get('c1'),
      isNull,
    );

    await purger.purgeCourse('c1');
    await Future<void>.delayed(Duration.zero);
    expect(repository.getCachedViolationsSync('c1', 's1'), isNull);
  });

  test('CourseAccessRevokedException purges live_sessions_box and returns CourseAccessRevokedFailure', () async {
    await localDataSource.replaceLiveSessions('c1', [scheduledModel]);
    when(() => remoteDataSource.getLiveSessions('c1'))
        .thenThrow(const CourseAccessRevokedException('Not enrolled', 403));

    final result = await repository.getLiveSessions('c1', forceRefresh: true);
    expect(
      result.fold((l) => l, (_) => null),
      isA<CourseAccessRevokedFailure>(),
    );
    expect(repository.getCachedLiveSessionsSync('c1'), isNull);
  });
}
