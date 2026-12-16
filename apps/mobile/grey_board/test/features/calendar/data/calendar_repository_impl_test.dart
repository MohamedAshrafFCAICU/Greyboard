import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/calendar/data/datasources/calendar_local_data_source.dart';
import 'package:grey_board/features/calendar/data/datasources/calendar_remote_data_source.dart';
import 'package:grey_board/features/calendar/data/models/aggregated_calendar_event_model.dart';
import 'package:grey_board/features/calendar/data/repositories/calendar_repository_impl.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_event.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_inputs.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock implements ICalendarRemoteDataSource {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late Directory hiveDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late CalendarLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late CalendarRepositoryImpl repository;

  AggregatedCalendarEventModel makePersonal(
    String id,
    String title, {
    required DateTime start,
    DateTime? end,
    String color = '#3b82f6',
    bool isRecurring = false,
    String? groupId,
  }) => AggregatedCalendarEventModel(
    id: id,
    title: title,
    startDateTime: start.toUtc(),
    endDateTime: (end ?? start.add(const Duration(hours: 1))).toUtc(),
    colorHex: color,
    eventSource: CalendarEventSource.personal,
    isRecurring: isRecurring,
    recurrenceGroupId: groupId,
  );

  AggregatedCalendarEventModel makeCourseEvent(
    String id,
    String courseId,
    String title, {
    required DateTime start,
  }) => AggregatedCalendarEventModel(
    id: id,
    title: title,
    startDateTime: start.toUtc(),
    endDateTime: start.add(const Duration(hours: 1)).toUtc(),
    colorHex: '#4A90D9',
    eventSource: CalendarEventSource.course,
    courseId: courseId,
    courseName: 'Course $courseId',
    eventType: CalendarCourseEventType.lecture,
  );

  setUpAll(() {
    registerFallbackValue(
      CreatePersonalEventInput(
        title: 'Fallback',
        startDateTime: DateTime.utc(2026, 12, 16, 9),
        endDateTime: DateTime.utc(2026, 12, 16, 10),
      ),
    );
    registerFallbackValue(
      UpdatePersonalEventInput(
        eventId: 'p1',
        title: 'Fallback',
        startDateTime: DateTime.utc(2026, 12, 16, 9),
        endDateTime: DateTime.utc(2026, 12, 16, 10),
      ),
    );
    registerFallbackValue(const DeletePersonalEventInput(eventId: 'p1'));
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_global_cal_repo_');
    Hive.init(hiveDir.path);
    storage = StorageService(secureStorage: _MockSecureStorage());
    await storage.initEncryption(
      _MockSecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.courseCalendarBox);
    storage.registerUserBox(StorageKeys.personalCalendarBox);
    await storage.openUserBoxes('user_a');

    purger = CourseCacheSecurityPurger(storageService: storage);
    localDataSource = CalendarLocalDataSourceImpl(storageService: storage);
    remoteDataSource = _MockRemoteDataSource();
    repository = CalendarRepositoryImpl(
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

  test(
    'coinciding Rule 10 loads share _inFlightLoad and seed 0ms sync snapshot',
    () async {
      final completer = Completer<List<AggregatedCalendarEventModel>>();
      when(() => remoteDataSource.getAggregatedEvents(isArabic: false))
          .thenAnswer((_) => completer.future);

      final f1 = repository.getAggregatedEvents();
      final f2 = repository.getAggregatedEvents();
      expect(identical(f1, f2), isTrue);

      completer.complete([
        makePersonal('p1', 'Gym', start: DateTime.utc(2026, 12, 20, 17)),
      ]);
      await Future.wait([f1, f2]);

      verify(() => remoteDataSource.getAggregatedEvents(isArabic: false))
          .called(1);

      final cachedSync = repository.getCachedCalendarSync();
      expect(cachedSync, isNotNull);
      expect(cachedSync!.isHydrated, isTrue);
      expect(cachedSync.events.single.title, equals('Gym'));

      // Second read returns cached copy via Rule 10 without hitting remote.
      final third = await repository.getAggregatedEvents();
      expect(third.isRight(), isTrue);
      verifyNoMoreInteractions(remoteDataSource);
    },
  );

  test('updatePersonalEvent with updateAllInGroup updates future series metadata while preserving timestamps', () async {
    final future1Start = DateTime.now().toUtc().add(const Duration(days: 2));
    final future2Start = DateTime.now().toUtc().add(const Duration(days: 9));
    final pastStart = DateTime.now().toUtc().subtract(const Duration(days: 5));

    await localDataSource.saveEventsSnapshot([
      makePersonal(
        'past',
        'Old',
        start: pastStart,
        isRecurring: true,
        groupId: 'g1',
      ),
      makePersonal(
        'f1',
        'Old',
        start: future1Start,
        isRecurring: true,
        groupId: 'g1',
      ),
      makePersonal(
        'f2',
        'Old',
        start: future2Start,
        isRecurring: true,
        groupId: 'g1',
      ),
    ], markHydrated: true);

    when(() => remoteDataSource.updatePersonalEvent(any(), isArabic: false))
        .thenAnswer(
          (_) async => makePersonal(
            'f1',
            'Updated Series',
            start: future1Start,
            color: '#10b981',
            isRecurring: true,
            groupId: 'g1',
          ),
        );

    await repository.updatePersonalEvent(
      UpdatePersonalEventInput(
        eventId: 'f1',
        title: 'Updated Series',
        startDateTime: future1Start,
        endDateTime: future1Start.add(const Duration(hours: 1)),
        colorHex: '#10b981',
        updateAllInGroup: true,
        recurrenceGroupId: 'g1',
      ),
    );

    final cached = localDataSource.getCachedEvents();
    expect(cached.firstWhere((e) => e.id == 'past').title, equals('Old'));
    expect(
      cached.firstWhere((e) => e.id == 'f1').title,
      equals('Updated Series'),
    );
    final f2 = cached.firstWhere((e) => e.id == 'f2');
    expect(f2.title, equals('Updated Series'));
    expect(f2.colorHex, equals('#10b981'));
    expect(f2.startDateTime.day, equals(future2Start.day));
  });

  test('deletePersonalEvent(deleteAll: true) deletes full personal series and purger prunes dropped course events', () async {
    final start = DateTime.utc(2026, 12, 20, 9);
    await localDataSource.saveEventsSnapshot([
      makePersonal(
        'p1',
        'Weekly',
        start: start,
        isRecurring: true,
        groupId: 'g1',
      ),
      makePersonal(
        'p2',
        'Weekly',
        start: start.add(const Duration(days: 7)),
        isRecurring: true,
        groupId: 'g1',
      ),
      makeCourseEvent('c_ev1', 'c1', 'Course 1 Event', start: start),
      makeCourseEvent('c_ev2', 'c2', 'Course 2 Event', start: start),
    ], markHydrated: true);

    when(() => remoteDataSource.deletePersonalEvent(any()))
        .thenAnswer((_) async {});

    await repository.deletePersonalEvent(
      const DeletePersonalEventInput(
        eventId: 'p1',
        deleteAll: true,
        recurrenceGroupId: 'g1',
      ),
    );

    expect(
      localDataSource.getCachedEvents().map((e) => e.id),
      equals(['c_ev1', 'c_ev2']),
    );

    // Selective deleteCalendar=true prunes c1 cleanly while keeping c2.
    final firstPruneFuture = repository.calendarUpdates.first;
    await purger.purgeCourseCalendar('c1');
    final firstPruned = await firstPruneFuture;

    expect(
      localDataSource.getCachedEvents().map((e) => e.id),
      equals(['c_ev2']),
    );
    expect(firstPruned.map((e) => e.id), equals(['c_ev2']));

    // Full course purge prunes c2 cleanly.
    final secondPruneFuture = repository.calendarUpdates.first;
    await purger.purgeCourse('c2');
    final secondPruned = await secondPruneFuture;

    expect(localDataSource.getCachedEvents(), isEmpty);
    expect(secondPruned, isEmpty);
  });
}
