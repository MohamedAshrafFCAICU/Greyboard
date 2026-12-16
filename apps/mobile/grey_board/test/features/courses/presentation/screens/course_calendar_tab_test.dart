import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/calendar/app_calendar_day_cell.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_calendar_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_calendar_events_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_calendar_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_calendar_editor_sheet.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockCalendarRepository extends Mock
    implements ICourseCalendarRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockCalendarRepository calendarRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<({String courseId, List<CourseCalendarEvent> events})>
  calUpdates;
  late StreamController<String> calRemoved;

  CourseDetail makeCourse({
    CourseUserRole role = CourseUserRole.creator,
    bool isArchived = false,
  }) => CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: role,
    isArchived: isArchived,
  );

  final now = DateTime.now();
  final manualEvent = CourseCalendarEvent(
    id: 'e1',
    courseId: 'c1',
    title: 'Guest Lecture',
    description: 'Byzantine consensus overview.',
    startDateTime: DateTime(now.year, now.month, now.day, 10, 0).toUtc(),
    endDateTime: DateTime(now.year, now.month, now.day, 11, 30).toUtc(),
    eventType: CourseCalendarEventType.lecture,
    source: CourseCalendarEventSource.manual,
    colorHex: '#4A90D9',
    createdByUserName: 'Dr. Ali',
  );
  final autoQuizEvent = CourseCalendarEvent(
    id: 'e2',
    courseId: 'c1',
    title: 'Midterm Quiz',
    startDateTime: DateTime(now.year, now.month, now.day, 14, 0).toUtc(),
    endDateTime: DateTime(now.year, now.month, now.day, 15, 0).toUtc(),
    eventType: CourseCalendarEventType.quiz,
    source: CourseCalendarEventSource.autoQuiz,
    linkedEntityId: 'q1',
    colorHex: '#E67E22',
  );

  setUp(() {
    courseRepo = _MockCourseRepository();
    calendarRepo = _MockCalendarRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    calUpdates =
        StreamController<
          ({String courseId, List<CourseCalendarEvent> events})
        >.broadcast();
    calRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => calendarRepo.calendarUpdates)
        .thenAnswer((_) => calUpdates.stream);
    when(() => calendarRepo.courseRemovedEvents)
        .thenAnswer((_) => calRemoved.stream);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await calUpdates.close();
    await calRemoved.close();
  });

  Future<CourseCalendarBloc> pumpCalendarTab(
    WidgetTester tester, {
    required CourseDetail course,
    required List<CourseCalendarEvent> events,
    Locale locale = const Locale('en'),
    String? currentUserId,
    String? currentUserFullName,
  }) async {
    when(() => courseRepo.getCachedCourseDetailSync('c1', isArchivedHint: null))
        .thenReturn(course);
    when(
      () => courseRepo.getCourseDetail(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));
    when(
      () => calendarRepo.getCachedCalendarSync('c1'),
    ).thenReturn(CourseCalendarCacheSnapshot(events: events, isHydrated: true));
    when(
      () => calendarRepo.getCourseEvents(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(events));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: 'c1',
      initialTab: CourseWorkspaceTab.calendar,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final calendarBloc = CourseCalendarBloc(
      courseId: 'c1',
      repository: calendarRepo,
      getCourseCalendarEventsUseCase: GetCourseCalendarEventsUseCase(
        calendarRepo,
      ),
      createCourseCalendarEventUseCase: CreateCourseCalendarEventUseCase(
        calendarRepo,
      ),
      updateCourseCalendarEventUseCase: UpdateCourseCalendarEventUseCase(
        calendarRepo,
      ),
      deleteCourseCalendarEventUseCase: DeleteCourseCalendarEventUseCase(
        calendarRepo,
      ),
    );
    addTearDown(() async {
      await workspaceBloc.close();
      await calendarBloc.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.getThemeData(AppThemeMode.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CourseWorkspaceScreen(
          key: ValueKey(
            '${course.courseId}_${course.userRole.name}_${course.isArchived}_${locale.languageCode}',
          ),
          courseId: 'c1',
          initialTab: CourseWorkspaceTab.calendar,
          bloc: workspaceBloc,
          calendarBloc: calendarBloc,
          currentUserId: currentUserId,
          currentUserFullName: currentUserFullName,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return calendarBloc;
  }

  testWidgets(
    'shows FAB for active creator, read-only Auto-synced badge on quiz, and hides edit/delete for archived/student',
    (tester) async {
      await pumpCalendarTab(
        tester,
        course: makeCourse(role: CourseUserRole.creator, isArchived: false),
        events: [manualEvent, autoQuizEvent],
      );

      expect(
        find.byKey(const Key('course_calendar_workspace_fab')),
        findsOneWidget,
      );
      expect(find.text('Auto-synced'), findsOneWidget);
      // Only manualEvent exposes edit & delete buttons (1 each, not 2).
      expect(find.byIcon(AppIcons.edit), findsOneWidget);
      expect(find.byIcon(AppIcons.trash), findsOneWidget);

      // Archived course hides FAB and edit/delete buttons.
      await pumpCalendarTab(
        tester,
        course: makeCourse(role: CourseUserRole.creator, isArchived: true),
        events: [manualEvent, autoQuizEvent],
      );
      expect(
        find.byKey(const Key('course_calendar_workspace_fab')),
        findsNothing,
      );
      expect(find.byIcon(AppIcons.edit), findsNothing);
      expect(find.byIcon(AppIcons.trash), findsNothing);
    },
  );

  testWidgets('renders Arabic RTL calendar tab cleanly', (tester) async {
    await pumpCalendarTab(
      tester,
      course: makeCourse(role: CourseUserRole.student),
      events: [manualEvent],
      locale: const Locale('ar'),
    );

    expect(
      find.byKey(const Key('course_calendar_workspace_fab')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('course_calendar_event_e1')),
        matching: find.text('Guest Lecture'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'opens on current month/year, highlights Fri+Sat weekends only, and omits/maps UUID creator attribution',
    (tester) async {
      const creatorGuid = '4b2f9cea-5b74-427e-d490-08df5873b2f7';
      const otherGuid = '11111111-2222-3333-4444-555555555555';
      final selfEvent = CourseCalendarEvent(
        id: 'e_self',
        courseId: 'c1',
        title: 'Creator Event',
        startDateTime: DateTime(now.year, now.month, now.day, 9, 0).toUtc(),
        endDateTime: DateTime(now.year, now.month, now.day, 10, 0).toUtc(),
        eventType: CourseCalendarEventType.lecture,
        source: CourseCalendarEventSource.manual,
        colorHex: '#4A90D9',
        createdByUserName: creatorGuid,
      );
      final unknownUuidEvent = CourseCalendarEvent(
        id: 'e_other',
        courseId: 'c1',
        title: 'Other Event',
        startDateTime: DateTime(now.year, now.month, now.day, 12, 0).toUtc(),
        endDateTime: DateTime(now.year, now.month, now.day, 13, 0).toUtc(),
        eventType: CourseCalendarEventType.lab,
        source: CourseCalendarEventSource.manual,
        colorHex: '#50C878',
        createdByUserName: otherGuid,
      );

      await pumpCalendarTab(
        tester,
        course: makeCourse(role: CourseUserRole.creator),
        events: [selfEvent, unknownUuidEvent],
        currentUserId: creatorGuid,
      );

      final expectedMonth = DateFormat('MMM', 'en').format(now);
      final expectedYear = DateFormat('yyyy', 'en').format(now);
      expect(
        find.text('$expectedMonth \u2066$expectedYear\u2069'),
        findsOneWidget,
      );
      expect(find.textContaining('2000'), findsNothing);

      // Verify Fri + Sat highlight as weekend while Sunday is normal workday,
      // both before and after toggling startOnSaturday.
      void verifyEgyptWeekends() {
        final theme = AppTheme.getThemeData(AppThemeMode.light);
        final expectedWeekendColor = theme.colorScheme.error.withValues(
          alpha: 0.82,
        );
        final cells = tester
            .widgetList<AppCalendarDayCell>(find.byType(AppCalendarDayCell))
            .where((c) => c.isCurrentMonth && !c.isSelected && !c.isToday)
            .toList(growable: false);
        final fridayCell = cells.firstWhere(
          (c) => c.day.weekday == DateTime.friday,
        );
        final saturdayCell = cells.firstWhere(
          (c) => c.day.weekday == DateTime.saturday,
        );
        final sundayCell = cells.firstWhere(
          (c) => c.day.weekday == DateTime.sunday,
        );

        Text? dayTextFor(DateTime d) {
          final key = Key(
            'calendar_day_${d.year}_${d.month.toString().padLeft(2, '0')}_${d.day.toString().padLeft(2, '0')}',
          );
          final textFinder = find.descendant(
            of: find.byKey(key),
            matching: find.text('\u2066${d.day}\u2069'),
          );
          return tester.widget<Text>(textFinder.first);
        }

        expect(
          dayTextFor(fridayCell.day)?.style?.color,
          equals(expectedWeekendColor),
        );
        expect(
          dayTextFor(saturdayCell.day)?.style?.color,
          equals(expectedWeekendColor),
        );
        expect(
          dayTextFor(sundayCell.day)?.style?.color,
          equals(theme.colorScheme.onSurface),
        );
      }

      verifyEgyptWeekends();
      await tester.tap(
        find.byKey(const Key('calendar_toggle_week_start_button')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      verifyEgyptWeekends();

      // Expand both events: self UUID maps to "Added by you", unknown UUID is omitted.
      final selfCard = find.byKey(const Key('course_calendar_event_e_self'));
      await tester.ensureVisible(selfCard);
      await tester.pumpAndSettle();
      await tester.tap(selfCard);
      final otherCard = find.byKey(const Key('course_calendar_event_e_other'));
      await tester.ensureVisible(otherCard);
      await tester.pumpAndSettle();
      await tester.tap(otherCard);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Added by you'), findsOneWidget);
      expect(find.textContaining(otherGuid), findsNothing);
    },
  );

  testWidgets(
    'editor showDatePicker clamps pre-2020 initialDate safely without assertion error',
    (tester) async {
      final calBloc = await pumpCalendarTab(
        tester,
        course: makeCourse(role: CourseUserRole.creator),
        events: const [],
      );

      final ctx = tester.element(find.byType(CourseWorkspaceScreen));
      unawaited(
        CourseCalendarEditorSheet.showAndCreate(
          ctx,
          courseId: 'c1',
          bloc: calBloc,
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
}
