import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_event.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_filter.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_inputs.dart';
import 'package:grey_board/features/calendar/domain/repositories/i_calendar_repository.dart';
import 'package:grey_board/features/calendar/domain/usecases/create_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/delete_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/get_aggregated_calendar_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/update_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/presentation/bloc/calendar_bloc.dart';
import 'package:grey_board/features/calendar/presentation/bloc/calendar_event.dart';
import 'package:grey_board/features/calendar/presentation/bloc/calendar_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCalendarRepository extends Mock implements ICalendarRepository {}

void main() {
  late _MockCalendarRepository repository;
  late StreamController<List<CalendarEvent>> updatesController;

  final personalEvent = CalendarEvent(
    id: 'p1',
    title: 'Personal Study',
    startDateTime: DateTime.utc(2026, 12, 16, 9, 0),
    endDateTime: DateTime.utc(2026, 12, 16, 10, 0),
    colorHex: '#3b82f6',
    eventSource: CalendarEventSource.personal,
  );
  final courseEvent = CalendarEvent(
    id: 'c_ev1',
    title: 'OS Lab',
    startDateTime: DateTime.utc(2026, 12, 16, 13, 0),
    endDateTime: DateTime.utc(2026, 12, 16, 15, 0),
    colorHex: '#50C878',
    eventSource: CalendarEventSource.course,
    courseId: 'c1',
    courseName: 'Operating Systems',
    eventType: CalendarCourseEventType.lab,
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

  setUp(() {
    repository = _MockCalendarRepository();
    updatesController = StreamController<List<CalendarEvent>>.broadcast();
    when(() => repository.getCachedCalendarSync()).thenReturn(null);
    when(() => repository.calendarUpdates)
        .thenAnswer((_) => updatesController.stream);
  });

  tearDown(() async {
    await updatesController.close();
  });

  CalendarBloc buildBloc() => CalendarBloc(
    repository: repository,
    getAggregatedCalendarUseCase: GetAggregatedCalendarUseCase(repository),
    createPersonalEventUseCase: CreatePersonalEventUseCase(repository),
    updatePersonalEventUseCase: UpdatePersonalEventUseCase(repository),
    deletePersonalEventUseCase: DeletePersonalEventUseCase(repository),
  );

  test('seeds 0ms initial state synchronously when cache exists', () {
    when(() => repository.getCachedCalendarSync()).thenReturn(
      CalendarCacheSnapshot(
        events: [personalEvent, courseEvent],
        isHydrated: true,
      ),
    );
    final bloc = buildBloc();
    addTearDown(bloc.close);

    expect(bloc.state.status, equals(CalendarStatus.loaded));
    expect(bloc.state.events, hasLength(2));
    expect(bloc.state.hasVisibleContent, isTrue);
  });

  blocTest<CalendarBloc, CalendarState>(
    'suppresses passive NetworkFailure when cached content is visible',
    setUp: () {
      when(() => repository.getCachedCalendarSync()).thenReturn(
        CalendarCacheSnapshot(events: [personalEvent], isHydrated: true),
      );
      when(() => repository.getAggregatedEvents(forceRefresh: false))
          .thenAnswer((_) async => const Left(NetworkFailure('Offline')));
    },
    build: buildBloc,
    act: (bloc) => bloc.add(const CalendarLoadRequested()),
    expect: () => [
      isA<CalendarState>()
          .having((s) => s.isRefreshing, 'isRefreshing', isTrue)
          .having((s) => s.actionError, 'actionError', isNull),
      isA<CalendarState>()
          .having((s) => s.isRefreshing, 'isRefreshing', isFalse)
          .having((s) => s.actionError, 'actionError', isNull),
    ],
  );

  test('filters by source & course and auto-resets selectedCourseId on personal switch or purge', () async {
    when(() => repository.getCachedCalendarSync()).thenReturn(
      CalendarCacheSnapshot(
        events: [personalEvent, courseEvent],
        isHydrated: true,
      ),
    );
    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(const CalendarCourseFilterSelected('c1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.selectedCourseId, equals('c1'));
    expect(bloc.state.filteredEvents, equals([courseEvent]));

    // Switching sourceFilter to personal resets selectedCourseId cleanly.
    bloc.add(const CalendarSourceFilterChanged(CalendarSourceFilter.personal));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.selectedCourseId, isNull);
    expect(bloc.state.filteredEvents, equals([personalEvent]));

    // Select course c1 again, then simulate purge stream removing c1.
    bloc.add(const CalendarSourceFilterChanged(CalendarSourceFilter.courses));
    bloc.add(const CalendarCourseFilterSelected('c1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.selectedCourseId, equals('c1'));

    updatesController.add([personalEvent]);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.selectedCourseId, isNull);
    expect(bloc.state.courseOptions, isEmpty);
  });

  test(
    'decouples month navigation from selectedDate and Today resets both',
    () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      final picked = DateTime(2026, 12, 16);
      bloc.add(CalendarDateSelected(picked));
      bloc.add(CalendarMonthChanged(DateTime(2027, 2, 1)));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.focusedMonth, equals(DateTime(2027, 2, 1)));
      expect(bloc.state.selectedDate, equals(picked));

      bloc.add(const CalendarTodayRequested());
      await Future<void>.delayed(Duration.zero);

      final now = DateTime.now().toLocal();
      expect(bloc.state.focusedMonth, equals(DateTime(now.year, now.month, 1)));
      expect(
        bloc.state.selectedDate,
        equals(DateTime(now.year, now.month, now.day)),
      );
    },
  );
}
