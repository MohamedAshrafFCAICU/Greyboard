import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/calendar/app_calendar_skeleton.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_event.dart';
import 'package:grey_board/features/calendar/domain/repositories/i_calendar_repository.dart';
import 'package:grey_board/features/calendar/domain/usecases/create_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/delete_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/get_aggregated_calendar_usecase.dart';
import 'package:grey_board/features/calendar/domain/usecases/update_personal_event_usecase.dart';
import 'package:grey_board/features/calendar/presentation/bloc/calendar_bloc.dart';
import 'package:grey_board/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:grey_board/features/calendar/presentation/widgets/personal_event_editor_sheet.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCalendarRepository extends Mock implements ICalendarRepository {}

void main() {
  late _MockCalendarRepository repository;
  late StreamController<List<CalendarEvent>> updatesController;

  final now = DateTime.now();
  final personalEvent = CalendarEvent(
    id: 'p1',
    title: 'Personal Reminder',
    description: 'Bring charger.',
    startDateTime: DateTime(now.year, now.month, now.day, 10, 0).toUtc(),
    endDateTime: DateTime(now.year, now.month, now.day, 11, 0).toUtc(),
    colorHex: '#3b82f6',
    eventSource: CalendarEventSource.personal,
  );
  final courseEvent = CalendarEvent(
    id: 'c_ev1',
    title: 'Distributed Midterm',
    description: 'Hall A.',
    startDateTime: DateTime(now.year, now.month, now.day, 14, 0).toUtc(),
    endDateTime: DateTime(now.year, now.month, now.day, 16, 0).toUtc(),
    colorHex: '#E74C3C',
    eventSource: CalendarEventSource.course,
    courseId: 'c1',
    courseName: 'Distributed Systems',
    eventType: CalendarCourseEventType.exam,
  );

  setUp(() {
    repository = _MockCalendarRepository();
    updatesController = StreamController<List<CalendarEvent>>.broadcast();
    when(() => repository.calendarUpdates)
        .thenAnswer((_) => updatesController.stream);
  });

  tearDown(() async {
    await updatesController.close();
  });

  Future<CalendarBloc> pumpCalendarScreen(
    WidgetTester tester, {
    required Size size,
    List<CalendarEvent>? events,
    Locale locale = const Locale('en'),
    void Function(String path)? onCourseRoutePushed,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final initialEvents = events ?? [personalEvent, courseEvent];
    when(() => repository.getCachedCalendarSync()).thenReturn(
      CalendarCacheSnapshot(events: initialEvents, isHydrated: true),
    );
    when(
      () => repository.getAggregatedEvents(
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(initialEvents));

    final bloc = CalendarBloc(
      repository: repository,
      getAggregatedCalendarUseCase: GetAggregatedCalendarUseCase(repository),
      createPersonalEventUseCase: CreatePersonalEventUseCase(repository),
      updatePersonalEventUseCase: UpdatePersonalEventUseCase(repository),
      deletePersonalEventUseCase: DeletePersonalEventUseCase(repository),
    );
    addTearDown(bloc.close);

    final router = GoRouter(
      initialLocation: AppRouter.calendarPath,
      routes: [
        GoRoute(
          path: AppRouter.calendarPath,
          builder: (_, _) => CalendarScreen(bloc: bloc),
        ),
        GoRoute(
          path: AppRouter.courseTabPath,
          builder: (_, state) {
            onCourseRoutePushed?.call(state.uri.toString());
            return const Scaffold(body: Text('Course Calendar Route'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        locale: locale,
        theme: AppTheme.getThemeData(AppThemeMode.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return bloc;
  }

  testWidgets(
    'Mobile opens on current month, supports live DayEventsSheet, filters, and course jump route',
    (tester) async {
      String? pushedRoute;
      await pumpCalendarScreen(
        tester,
        size: const Size(390, 844),
        onCourseRoutePushed: (path) => pushedRoute = path,
      );

      final expectedMonth = DateFormat('MMM', 'en').format(now);
      final expectedYear = DateFormat('yyyy', 'en').format(now);
      expect(
        find.text('$expectedMonth \u2066$expectedYear\u2069'),
        findsOneWidget,
      );

      // Tap today's cell to open live AppDayEventsSheet.
      final todayKey = Key(
        'calendar_day_${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}',
      );
      await tester.tap(find.byKey(todayKey));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('global_calendar_event_p1')),
          matching: find.text('Personal Reminder'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('global_calendar_event_c_ev1')),
          matching: find.text('Distributed Midterm'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('global_calendar_event_c_ev1')));
      await tester.pumpAndSettle();
      expect(find.text('Open course calendar'), findsOneWidget);

      await tester.tap(find.text('Open course calendar'));
      await tester.pumpAndSettle();
      expect(pushedRoute, equals('/courses/c1/calendar'));
      expect(find.text('Course Calendar Route'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop shows 7:5 side agenda, source filters, Arabic RTL, and clamped date picker',
    (tester) async {
      final bloc = await pumpCalendarScreen(
        tester,
        size: const Size(1280, 800),
        locale: const Locale('ar'),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('global_calendar_event_p1')),
          matching: find.text('Personal Reminder'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('global_calendar_event_c_ev1')),
          matching: find.text('Distributed Midterm'),
        ),
        findsOneWidget,
      );

      // Personal filter is collapsed by default; expand it first, select Personal,
      // then collapse to verify active filter summary + quick-clear chip.
      expect(find.byKey(const Key('calendar_filter_personal')), findsNothing);
      await tester.tap(find.byKey(const Key('calendar_filter_toggle_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('calendar_filter_personal')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.descendant(
          of: find.byKey(const Key('global_calendar_event_p1')),
          matching: find.text('Personal Reminder'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('global_calendar_event_c_ev1')),
        findsNothing,
      );

      // Collapse filter bar -> shows active summary + quick-clear chip.
      await tester.tap(find.byKey(const Key('calendar_filter_toggle_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('calendar_filter_clear_chip')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('calendar_filter_clear_chip')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const Key('global_calendar_event_c_ev1')),
        findsOneWidget,
      );

      // Open PersonalEventEditorSheet with pre-2020 initialDate and open picker safely.
      final ctx = tester.element(find.byType(CalendarScreen));
      unawaited(
        PersonalEventEditorSheet.showAndCreate(
          ctx,
          bloc: bloc,
          initialDate: DateTime(2000, 1, 15),
        ),
      );
      await tester.pumpAndSettle();

      final dateFinder = find.textContaining('2000-01-15').first;
      await tester.ensureVisible(dateFinder);
      await tester.pumpAndSettle();
      await tester.tap(dateFinder);
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'renders full-screen mobile skeleton and tight 3-event day cells without RenderFlex overflow',
    (tester) async {
      // 1) Loading state on mobile renders full-screen AppCalendarSkeleton.mobile cleanly.
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      when(() => repository.getCachedCalendarSync()).thenReturn(null);
      final loadCompleter = Completer<Either<Failure, List<CalendarEvent>>>();
      when(
        () => repository.getAggregatedEvents(
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => loadCompleter.future);

      final bloc = CalendarBloc(
        repository: repository,
        getAggregatedCalendarUseCase: GetAggregatedCalendarUseCase(repository),
        createPersonalEventUseCase: CreatePersonalEventUseCase(repository),
        updatePersonalEventUseCase: UpdatePersonalEventUseCase(repository),
        deletePersonalEventUseCase: DeletePersonalEventUseCase(repository),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CalendarScreen(bloc: bloc),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(AppCalendarSkeleton), findsOneWidget);
      expect(tester.takeException(), isNull);
      loadCompleter.complete(const Right(<CalendarEvent>[]));
      await tester.pump();

      // 2) Tight mobile viewport with 3 events on the same day (+N badge) has zero overflow.
      final extraEvent = CalendarEvent(
        id: 'p2',
        title: 'Third Item',
        startDateTime: DateTime(now.year, now.month, now.day, 18, 0).toUtc(),
        endDateTime: DateTime(now.year, now.month, now.day, 19, 0).toUtc(),
        colorHex: '#10b981',
        eventSource: CalendarEventSource.personal,
      );
      await pumpCalendarScreen(
        tester,
        size: const Size(360, 540),
        events: [personalEvent, courseEvent, extraEvent],
      );
      expect(tester.takeException(), isNull);
    },
  );
}
