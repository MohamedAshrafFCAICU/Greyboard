import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_calendar_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_calendar_events_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_calendar_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_calendar_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_calendar_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseCalendarRepository extends Mock
    implements ICourseCalendarRepository {}

void main() {
  late _MockCourseCalendarRepository repository;
  late StreamController<({String courseId, List<CourseCalendarEvent> events})>
  updatesController;
  late StreamController<String> removedController;

  final sampleEvent = CourseCalendarEvent(
    id: 'e1',
    courseId: 'c1',
    title: 'Distributed Systems Lecture',
    startDateTime: DateTime.utc(2026, 12, 16, 9, 0),
    endDateTime: DateTime.utc(2026, 12, 16, 10, 30),
    eventType: CourseCalendarEventType.lecture,
    source: CourseCalendarEventSource.manual,
    colorHex: '#4A90D9',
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

  setUp(() {
    repository = _MockCourseCalendarRepository();
    updatesController =
        StreamController<
          ({String courseId, List<CourseCalendarEvent> events})
        >.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.getCachedCalendarSync('c1')).thenReturn(null);
    when(() => repository.calendarUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  CourseCalendarBloc buildBloc() => CourseCalendarBloc(
    courseId: 'c1',
    repository: repository,
    getCourseCalendarEventsUseCase: GetCourseCalendarEventsUseCase(repository),
    createCourseCalendarEventUseCase: CreateCourseCalendarEventUseCase(
      repository,
    ),
    updateCourseCalendarEventUseCase: UpdateCourseCalendarEventUseCase(
      repository,
    ),
    deleteCourseCalendarEventUseCase: DeleteCourseCalendarEventUseCase(
      repository,
    ),
  );

  test('seeds 0ms initial state synchronously when cache exists', () async {
    when(() => repository.getCachedCalendarSync('c1')).thenReturn(
      CourseCalendarCacheSnapshot(events: [sampleEvent], isHydrated: true),
    );
    final bloc = buildBloc();
    addTearDown(bloc.close);

    expect(bloc.state.status, equals(CourseCalendarStatus.loaded));
    expect(bloc.state.events, equals([sampleEvent]));
    expect(bloc.state.hasVisibleContent, isTrue);
  });

  blocTest<CourseCalendarBloc, CourseCalendarState>(
    'suppresses passive offline error toast when cached content is visible',
    setUp: () {
      when(() => repository.getCachedCalendarSync('c1')).thenReturn(
        CourseCalendarCacheSnapshot(events: [sampleEvent], isHydrated: true),
      );
      when(() => repository.getCourseEvents('c1', forceRefresh: false))
          .thenAnswer((_) async => const Left(NetworkFailure('Offline')));
    },
    build: buildBloc,
    act: (bloc) => bloc.add(const CourseCalendarLoadRequested()),
    expect: () => [
      isA<CourseCalendarState>()
          .having((s) => s.isRefreshing, 'isRefreshing', isTrue)
          .having((s) => s.actionError, 'actionError', isNull),
      isA<CourseCalendarState>()
          .having((s) => s.isRefreshing, 'isRefreshing', isFalse)
          .having((s) => s.actionError, 'actionError', isNull),
    ],
  );

  blocTest<CourseCalendarBloc, CourseCalendarState>(
    'toggles week start, expansion, and sets submitSuccessTimestamp on create',
    setUp: () {
      when(() => repository.createEvent(any()))
          .thenAnswer((_) async => Right([sampleEvent]));
    },
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const CourseCalendarWeekStartToggled());
      bloc.add(const CourseCalendarEventExpansionToggled('e1'));
      bloc.add(
        CourseCalendarCreateRequested(
          CreateCourseCalendarEventInput(
            courseId: 'c1',
            title: 'Lecture',
            startDateTime: DateTime.utc(2026, 12, 16, 9),
            endDateTime: DateTime.utc(2026, 12, 16, 10),
            eventType: CourseCalendarEventType.lecture,
          ),
        ),
      );
    },
    verify: (bloc) {
      expect(bloc.state.startOnSaturday, isTrue);
      expect(bloc.state.expandedEventIds, contains('e1'));
      expect(bloc.state.lastMutation, CourseCalendarMutationKind.created);
      expect(bloc.state.submitSuccessTimestamp, isNotNull);
    },
  );

  test(
    'sets accessRevoked when repository emits courseRemovedEvents',
    () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      removedController.add('c1');
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.accessRevoked, isTrue);
    },
  );

  test('month navigation updates focusedMonth only while preserving selectedDate, and Today resets both', () async {
    final bloc = buildBloc();
    addTearDown(bloc.close);

    final pickedDay = DateTime(2026, 12, 16);
    bloc.add(CourseCalendarDateSelected(pickedDay));
    bloc.add(CourseCalendarMonthChanged(DateTime(2027, 1, 1)));
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.focusedMonth, equals(DateTime(2027, 1, 1)));
    expect(bloc.state.selectedDate, equals(pickedDay));

    bloc.add(const CourseCalendarTodayRequested());
    await Future<void>.delayed(Duration.zero);

    final now = DateTime.now().toLocal();
    expect(bloc.state.focusedMonth, equals(DateTime(now.year, now.month, 1)));
    expect(
      bloc.state.selectedDate,
      equals(DateTime(now.year, now.month, now.day)),
    );
  });
}
