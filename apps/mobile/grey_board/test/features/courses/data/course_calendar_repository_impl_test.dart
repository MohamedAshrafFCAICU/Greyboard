import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_calendar_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_calendar_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_calendar_event_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_calendar_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_inputs.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock
    implements ICourseCalendarRemoteDataSource {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late Directory hiveDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late CourseCalendarLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late CourseCalendarRepositoryImpl repository;

  CourseCalendarEventModel makeModel(
    String id,
    String title, {
    required DateTime start,
    DateTime? end,
    bool isRecurring = false,
    String? groupId,
  }) => CourseCalendarEventModel(
    id: id,
    courseId: 'c1',
    title: title,
    startDateTime: start.toUtc(),
    endDateTime: (end ?? start.add(const Duration(hours: 1))).toUtc(),
    eventType: CourseCalendarEventType.lecture,
    source: CourseCalendarEventSource.manual,
    colorHex: '#4A90D9',
    isRecurring: isRecurring,
    recurrenceGroupId: groupId,
  );

  setUpAll(() {
    registerFallbackValue(
      CreateCourseCalendarEventInput(
        courseId: 'c1',
        title: 'Fallback',
        startDateTime: DateTime.utc(2026, 12, 16, 9),
        endDateTime: DateTime.utc(2026, 12, 16, 10),
        eventType: CourseCalendarEventType.lecture,
      ),
    );
    registerFallbackValue(
      UpdateCourseCalendarEventInput(
        courseId: 'c1',
        eventId: 'e1',
        title: 'Fallback',
        startDateTime: DateTime.utc(2026, 12, 16, 9),
        endDateTime: DateTime.utc(2026, 12, 16, 10),
        eventType: CourseCalendarEventType.lecture,
      ),
    );
    registerFallbackValue(
      const DeleteCourseCalendarEventInput(courseId: 'c1', eventId: 'e1'),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_cal_repo_');
    Hive.init(hiveDir.path);
    storage = StorageService(secureStorage: _MockSecureStorage());
    await storage.initEncryption(
      _MockSecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.courseCalendarBox);
    await storage.openUserBoxes('user_a');

    purger = CourseCacheSecurityPurger(storageService: storage);
    localDataSource = CourseCalendarLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemoteDataSource();
    repository = CourseCalendarRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await storage.closeUserBoxes();
    await Hive.close();
    if (await hiveDir.exists()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('0ms sync seed + Rule 10 + _inFlight coalescing', () async {
    final completer = Completer<List<CourseCalendarEventModel>>();
    when(
      () => remoteDataSource.getCourseEvents(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => completer.future);

    expect(repository.getCachedCalendarSync('c1'), isNull);

    final f1 = repository.getCourseEvents('c1');
    final f2 = repository.getCourseEvents('c1');
    completer.complete([
      makeModel('e1', 'Lecture 1', start: DateTime.utc(2026, 12, 16, 9)),
    ]);

    final results = await Future.wait([f1, f2]);
    expect(results[0].isRight(), isTrue);
    expect(results[1].isRight(), isTrue);
    verify(
      () => remoteDataSource.getCourseEvents(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    final seed = repository.getCachedCalendarSync('c1');
    expect(seed, isNotNull);
    expect(seed!.isHydrated, isTrue);
    expect(seed.events, hasLength(1));

    final secondRead = await repository.getCourseEvents('c1');
    expect(secondRead.isRight(), isTrue);
    verifyNever(
      () => remoteDataSource.getCourseEvents(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    );
  });

  test('in-place cache patching for series update & delete', () async {
    final nowRaw = DateTime.now().toUtc();
    final nowSec = DateTime.utc(
      nowRaw.year,
      nowRaw.month,
      nowRaw.day,
      nowRaw.hour,
      nowRaw.minute,
      nowRaw.second,
    );
    final past = nowSec.subtract(const Duration(days: 7));
    final future1 = nowSec.add(const Duration(days: 7));
    final future2 = nowSec.add(const Duration(days: 14));

    await localDataSource.saveEventsSnapshot('c1', [
      makeModel('e_past', 'Old', start: past, isRecurring: true, groupId: 'g1'),
      makeModel(
        'e_f1',
        'Old',
        start: future1,
        isRecurring: true,
        groupId: 'g1',
      ),
      makeModel(
        'e_f2',
        'Old',
        start: future2,
        isRecurring: true,
        groupId: 'g1',
      ),
    ], markHydrated: true);

    when(
      () =>
          remoteDataSource.updateEvent(any(), isArabic: any(named: 'isArabic')),
    ).thenAnswer(
      (_) async => makeModel(
        'e_f1',
        'Updated Series',
        start: future1,
        isRecurring: true,
        groupId: 'g1',
      ),
    );

    await repository.updateEvent(
      UpdateCourseCalendarEventInput(
        courseId: 'c1',
        eventId: 'e_f1',
        title: 'Updated Series',
        startDateTime: future1,
        endDateTime: future1.add(const Duration(hours: 1)),
        eventType: CourseCalendarEventType.lab,
        updateAllInGroup: true,
        recurrenceGroupId: 'g1',
      ),
    );

    final afterUpdate = localDataSource.getCachedEvents('c1');
    expect(afterUpdate.firstWhere((e) => e.id == 'e_past').title, 'Old');
    expect(
      afterUpdate.firstWhere((e) => e.id == 'e_f2').title,
      'Updated Series',
    );
    expect(
      afterUpdate.firstWhere((e) => e.id == 'e_f2').startDateTime,
      future2,
    );

    when(() => remoteDataSource.deleteEvent(any())).thenAnswer((_) async {});
    await repository.deleteEvent(
      const DeleteCourseCalendarEventInput(
        courseId: 'c1',
        eventId: 'e_f1',
        deleteAll: true,
        recurrenceGroupId: 'g1',
      ),
    );
    expect(localDataSource.getCachedEvents('c1'), isEmpty);
  });

  test('CourseAccessRevokedException purges course_calendar_box and emits removed event', () async {
    await localDataSource.saveEventsSnapshot('c1', [
      makeModel('e1', 'Lecture 1', start: DateTime.utc(2026, 12, 16, 9)),
    ], markHydrated: true);

    final removed = <String>[];
    final sub = repository.courseRemovedEvents.listen(removed.add);
    addTearDown(sub.cancel);

    when(
      () => remoteDataSource.getCourseEvents(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenThrow(const CourseAccessRevokedException('Forbidden', 403));

    final res = await repository.getCourseEvents('c1', forceRefresh: true);
    await Future<void>.delayed(Duration.zero);

    expect(res.fold((l) => l, (_) => null), isA<CourseAccessRevokedFailure>());
    expect(localDataSource.getCachedEvents('c1'), isEmpty);
    expect(removed, equals(['c1']));
  });
}
