import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/features/courses/domain/entities/course_announcement.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_member.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/entities/delete_course_options.dart';
import 'package:grey_board/features/courses/domain/entities/material_module.dart';
import 'package:grey_board/features/courses/domain/entities/offline_vault_entities.dart';
import 'package:grey_board/features/courses/domain/entities/update_course_input.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_calendar_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_content_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_offline_vault_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_people_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/create_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/create_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_material_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcement_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcements_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_calendar_events_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_content_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_people_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/manage_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_course_materials_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_material_modules_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollments_bulk_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_calendar_event_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/upload_course_material_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcements_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_calendar_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_content_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_offline_vault_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_people_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_settings_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/remove_course_cubit.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/components/course_workspace_mobile_layout.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_workspace_tab_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockOfflineVaultRepo extends Mock
    implements ICourseOfflineVaultRepository {}

class _MockAnnRepo extends Mock implements IAnnouncementRepository {}

class _MockContentRepo extends Mock implements ICourseContentRepository {}

class _MockPeopleRepo extends Mock implements ICoursePeopleRepository {}

class _MockCalendarRepo extends Mock implements ICourseCalendarRepository {}

void main() {
  late _MockCourseRepository repository;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> removedEvents;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    description: 'Consensus, replication, and fault tolerance.',
    generatedCode: 'DIST2026',
    maxStudents: 60,
    specifiedDomain: 'fcai.cu.edu.eg',
    coursePolicy: 'Attendance >= 75%.',
    gradingPolicy: 'Midterm 30%, Final 50%, Labs 20%.',
    numberOfStudentsEnrolled: 42,
    allowWaitlist: true,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
    idGenType: StudentIdGenerationType.auto,
  );

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 42,
    allowWaitlist: false,
    visibility: CourseVisibility.private,
    userRole: CourseUserRole.student,
    studentIdInCourse: '20220456',
  );

  setUpAll(() {
    registerFallbackValue(
      const UpdateCourseInput(courseId: 'c1', courseName: 'Fallback'),
    );
    registerFallbackValue(const DeleteCourseOptions(deleteCourse: true));
  });

  setUp(() {
    repository = _MockCourseRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    removedEvents = StreamController<String>.broadcast();

    when(() => repository.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedEvents.stream);
  });

  tearDown(() async {
    await detailUpdates.close();
    await removedEvents.close();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildApp({
    required CourseDetail course,
    CourseWorkspaceTab initialTab = CourseWorkspaceTab.announcements,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
    CourseSettingsCubit? settingsCubit,
    RemoveCourseCubit? removeCubit,
  }) {
    when(
      () => repository.getCachedCourseDetailSync(
        course.courseId,
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(course);
    when(
      () => repository.getCourseDetail(
        course.courseId,
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));

    final bloc = CourseWorkspaceBloc(
      courseId: course.courseId,
      initialTab: initialTab,
      repository: repository,
      getCourseDetailUseCase: GetCourseDetailUseCase(repository),
      leaveCourseUseCase: LeaveCourseUseCase(repository),
    );

    return MaterialApp(
      theme: AppTheme.getThemeData(
        AppThemeMode.light,
        languageCode: locale.languageCode,
      ),
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: CourseWorkspaceScreen(
        courseId: course.courseId,
        initialTab: initialTab,
        bloc: bloc,
        settingsCubit: settingsCubit,
        removeCubit: removeCubit,
      ),
    );
  }

  testWidgets(
    'Creator sees 7 tabs, join code chip, pinned tab bar on scroll, Info & Settings & Remove actions',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      when(() => repository.updateCourse(any())).thenAnswer(
        (_) async =>
            Right(creatorCourse.copyWith(courseName: 'Distributed Systems II')),
      );

      final settingsCubit = CourseSettingsCubit(
        updateCourseUseCase: UpdateCourseUseCase(repository),
      );

      await tester.pumpWidget(
        buildApp(course: creatorCourse, settingsCubit: settingsCubit),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('workspace_join_code_chip')), findsOneWidget);
      expect(find.byKey(const Key('workspace_student_id_chip')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('workspace_tab_people')),
        120,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.byKey(const Key('workspace_tab_people')), findsOneWidget);
      expect(
        find.byKey(const Key('workspace_tab_body_announcements')),
        findsOneWidget,
      );

      // Verify SliverPersistentHeader pins CourseWorkspaceTabBar
      expect(find.byType(CourseWorkspaceTabBar), findsOneWidget);
      expect(
        tester
            .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
            .pinned,
        isTrue,
      );
      expect(find.byKey(const Key('workspace_tab_people')), findsOneWidget);

      // Verify duplicate AppBar info icon removed & 3-dots trigger is borderless
      expect(find.byKey(const Key('workspace_info_button')), findsNothing);
      final menuFinder = find.byKey(const Key('workspace_actions_menu'));
      expect(menuFinder, findsOneWidget);
      expect(
        find.descendant(of: menuFinder, matching: find.byType(IconButton)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: menuFinder, matching: find.byType(Container)),
        findsNothing,
      );

      // Open Info & Policies sheet via 3-dots menu
      await tester.tap(menuFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('workspace_menu_info')));
      await tester.pumpAndSettle();
      expect(find.text('Attendance >= 75%.'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Open Actions menu -> Course Settings
      await tester.tap(menuFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace_menu_settings')), findsOneWidget);
      expect(find.byKey(const Key('workspace_menu_remove')), findsOneWidget);
      expect(find.byKey(const Key('workspace_menu_leave')), findsNothing);

      await tester.tap(find.byKey(const Key('workspace_menu_settings')));
      await tester.pumpAndSettle();

      // Step 1 Continue stays enabled even when untouched
      final continueBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('course_settings_continue_button')),
      );
      expect(continueBtn.onPressed, isNotNull);

      await tester.ensureVisible(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.tap(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.pumpAndSettle();

      // Step 2 Save Changes is disabled when no changes were made
      final disabledSubmitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('course_settings_submit_button')),
      );
      expect(disabledSubmitBtn.onPressed, isNull);
      verifyNever(() => repository.updateCourse(any()));

      // Navigate back, edit & revert to verify dirty guard resets cleanly
      await tester.ensureVisible(
        find.byKey(const Key('course_settings_back_step_button')),
      );
      await tester.tap(
        find.byKey(const Key('course_settings_back_step_button')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('course_settings_name_field')),
        'Temporary Title',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('course_settings_name_field')),
        'Distributed Systems',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.tap(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppActionButton>(
              find.byKey(const Key('course_settings_submit_button')),
            )
            .onPressed,
        isNull,
      );

      // Make a real change and submit
      await tester.ensureVisible(
        find.byKey(const Key('course_settings_back_step_button')),
      );
      await tester.tap(
        find.byKey(const Key('course_settings_back_step_button')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('course_settings_name_field')),
        'Distributed Systems II',
      );
      await tester.ensureVisible(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.tap(
        find.byKey(const Key('course_settings_continue_button')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('course_settings_submit_button')),
      );
      expect(
        tester
            .widget<AppActionButton>(
              find.byKey(const Key('course_settings_submit_button')),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const Key('course_settings_submit_button')));
      await tester.pumpAndSettle();

      verify(() => repository.updateCourse(any())).called(1);
    },
  );

  testWidgets(
    'Student hides People tab, falls back from /people deep link, shows Student ID and Leave Course',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      when(() => repository.leaveCourse('c1'))
          .thenAnswer((_) async => const Right(unit));

      await tester.pumpWidget(
        buildApp(course: studentCourse, initialTab: CourseWorkspaceTab.people),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('workspace_join_code_chip')), findsNothing);
      expect(
        find.byKey(const Key('workspace_student_id_chip')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('workspace_tab_people')), findsNothing);
      expect(
        find.byKey(const Key('workspace_tab_body_announcements')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('workspace_actions_menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace_menu_leave')), findsOneWidget);
      expect(find.byKey(const Key('workspace_menu_settings')), findsNothing);

      await tester.tap(find.byKey(const Key('workspace_menu_leave')));
      await tester.pumpAndSettle();

      // Confirm leave dialog
      await tester.tap(find.text('Leave Course').last);
      await tester.pumpAndSettle();
      verify(() => repository.leaveCourse('c1')).called(1);
    },
  );

  testWidgets(
    'Archived course shows read-only notice and hides Course Settings while allowing Remove Course',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final archivedCreator = creatorCourse.copyWith(isArchived: true);
      when(() => repository.deleteCourse('c1', any())).thenAnswer(
        (_) async => const Right(DeleteCourseResult(courseDeleted: false)),
      );
      final removeCubit = RemoveCourseCubit(
        deleteCourseUseCase: DeleteCourseUseCase(repository),
      );

      await tester.pumpWidget(
        buildApp(course: archivedCreator, removeCubit: removeCubit),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const Key('course_workspace_archived_notice')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('workspace_actions_menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace_menu_settings')), findsNothing);
      expect(find.byKey(const Key('workspace_menu_remove')), findsOneWidget);

      await tester.tap(find.byKey(const Key('workspace_menu_remove')));
      await tester.pumpAndSettle();

      // Empty submit shows inline validation error
      await tester.tap(find.byKey(const Key('remove_course_submit_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('remove_course_selection_error')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('remove_section_announcements_checkbox')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('remove_course_submit_button')));
      await tester.pumpAndSettle();

      verify(() => repository.deleteCourse('c1', any())).called(1);
      // Partial delete does NOT trigger a redundant UI forceRefresh reload.
      verifyNever(
        () => repository.getCourseDetail(
          'c1',
          forceRefresh: true,
          isArchivedHint: any(named: 'isArchivedHint'),
        ),
      );
    },
  );

  testWidgets(
    'CourseWorkspaceMobileLayout collapses hero banner while pinning tab bar on tall content',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CourseWorkspaceMobileLayout(
              course: creatorCourse,
              activeTab: CourseWorkspaceTab.announcements,
              onTabSelected: (_) {},
              onRefresh: () async {},
              tabBodyOverride: const SizedBox(
                key: Key('tall_tab_overflow_stub'),
                height: 1800,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('course_workspace_banner_card')),
        findsOneWidget,
      );
      final initialBannerTop = tester
          .getTopLeft(find.byKey(const Key('course_workspace_banner_card')))
          .dy;
      expect(initialBannerTop, greaterThanOrEqualTo(0));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('course_workspace_banner_card')),
        findsNothing,
      );
      final pinnedBarTop = tester
          .getTopLeft(find.byType(CourseWorkspaceTabBar))
          .dy;
      expect(pinnedBarTop, equals(0.0));
    },
  );

  testWidgets(
    'CourseWorkspaceScreen renders cleanly in Arabic RTL at 1.2x across mobile, tablet, and desktop',
    (tester) async {
      for (final size in [
        const Size(390, 844),
        const Size(768, 1024),
        const Size(1280, 900),
      ]) {
        setViewport(tester, size);
        await tester.pumpWidget(
          buildApp(
            course: creatorCourse,
            locale: const Locale('ar'),
            textScale: 1.2,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byKey(const Key('course_workspace_banner_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'CourseWorkspaceScreen renders CourseOfflineBannerButton cleanly at 360dp and 1.2x scale in EN & AR on Archived course',
    (tester) async {
      final vaultRepo = _MockOfflineVaultRepo();
      when(() => vaultRepo.getCourseSummarySync('c1')).thenReturn(null);
      when(() => vaultRepo.watchCourseSummary('c1'))
          .thenAnswer((_) => const Stream<OfflineVaultCourseSummary?>.empty());
      when(() => vaultRepo.getTotalVaultUsageBytes())
          .thenAnswer((_) async => 0);

      const archivedStudent = CourseDetail(
        courseId: 'c1',
        courseName: 'Distributed Systems and Fault Tolerant Architecture',
        courseCode: 'CS 410',
        generatedCode: 'DIST2026',
        numberOfStudentsEnrolled: 42,
        allowWaitlist: false,
        visibility: CourseVisibility.private,
        userRole: CourseUserRole.student,
        isArchived: true,
        allowDeviceDownload: false,
      );

      for (final locale in const [Locale('en'), Locale('ar')]) {
        final vaultCubit = CourseOfflineVaultCubit(
          courseId: 'c1',
          repository: vaultRepo,
        );
        addTearDown(vaultCubit.close);
        setViewport(tester, const Size(360, 800));
        when(
          () => repository.getCachedCourseDetailSync(
            'c1',
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenReturn(archivedStudent);
        when(
          () => repository.getCourseDetail(
            'c1',
            forceRefresh: any(named: 'forceRefresh'),
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenAnswer((_) async => const Right(archivedStudent));

        final bloc = CourseWorkspaceBloc(
          courseId: 'c1',
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
        addTearDown(bloc.close);
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey<Locale>(locale),
            locale: locale,
            theme: AppTheme.getThemeData(AppThemeMode.light),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.2)),
              child: child!,
            ),
            home: CourseWorkspaceScreen(
              courseId: 'c1',
              bloc: bloc,
              offlineVaultCubit: vaultCubit,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.byKey(const Key('course_offline_banner_button')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'CourseWorkspaceTabBar renders live seeded counts for Announcements, Content, and People with zero extra GETs for unvisited tabs',
    (tester) async {
      setViewport(tester, const Size(430, 844));
      addTearDown(tester.pump);

      final annRepo = _MockAnnRepo();
      final contentRepo = _MockContentRepo();
      final peopleRepo = _MockPeopleRepo();
      final calRepo = _MockCalendarRepo();
      final annStream = StreamController<AnnouncementsCacheUpdate>.broadcast();
      final annRemoved = StreamController<String>.broadcast();
      final contentStream =
          StreamController<CourseContentCacheUpdate>.broadcast();
      final contentRemoved = StreamController<String>.broadcast();
      final peopleStream = StreamController<CoursePeopleSnapshot>.broadcast();
      final peopleRemoved = StreamController<String>.broadcast();
      final calStream =
          StreamController<
            ({String courseId, List<CourseCalendarEvent> events})
          >.broadcast();
      final calRemoved = StreamController<String>.broadcast();
      addTearDown(() async {
        await annStream.close();
        await annRemoved.close();
        await contentStream.close();
        await contentRemoved.close();
        await peopleStream.close();
        await peopleRemoved.close();
        await calStream.close();
        await calRemoved.close();
      });

      when(() => annRepo.announcementsUpdates)
          .thenAnswer((_) => annStream.stream);
      when(() => annRepo.courseRemovedEvents)
          .thenAnswer((_) => annRemoved.stream);
      when(() => contentRepo.contentUpdates)
          .thenAnswer((_) => contentStream.stream);
      when(() => contentRepo.courseRemovedEvents)
          .thenAnswer((_) => contentRemoved.stream);
      when(() => peopleRepo.peopleUpdates)
          .thenAnswer((_) => peopleStream.stream);
      when(() => peopleRepo.courseRemovedEvents)
          .thenAnswer((_) => peopleRemoved.stream);
      when(() => calRepo.calendarUpdates).thenAnswer((_) => calStream.stream);
      when(() => calRepo.courseRemovedEvents)
          .thenAnswer((_) => calRemoved.stream);

      when(
        () => repository.getCachedCourseDetailSync(
          'c1',
          isArchivedHint: any(named: 'isArchivedHint'),
        ),
      ).thenReturn(creatorCourse);
      when(
        () => repository.getCourseDetail(
          'c1',
          forceRefresh: any(named: 'forceRefresh'),
          isArchivedHint: any(named: 'isArchivedHint'),
        ),
      ).thenAnswer((_) async => const Right(creatorCourse));

      final annItems = [
        CourseAnnouncement(
          id: 'a1',
          courseId: 'c1',
          createdByUserId: 'u1',
          createdByName: 'Prof',
          title: 'Hello',
          content: 'World',
          isPinned: false,
          allowComments: true,
          isEdited: false,
          commentCount: 0,
          attachmentCount: 0,
          createdOn: DateTime.utc(2026, 12, 10),
        ),
      ];
      when(() => annRepo.getCachedAnnouncementsSync('c1')).thenReturn(
        AnnouncementsCacheSnapshot(items: annItems, isHydrated: true),
      );
      when(
        () => annRepo.getAnnouncements(
          'c1',
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) async => Right(annItems));

      final modules = [
        MaterialModule(
          moduleId: 'm1',
          courseId: 'c1',
          name: 'Week 1',
          orderIndex: 1,
          createdOn: DateTime.utc(2026, 12, 10),
        ),
        MaterialModule(
          moduleId: 'm2',
          courseId: 'c1',
          name: 'Week 2',
          orderIndex: 2,
          createdOn: DateTime.utc(2026, 12, 11),
        ),
      ];
      when(() => contentRepo.getCachedContentSync('c1')).thenReturn(
        CourseContentCacheSnapshot(items: modules, isHydrated: true),
      );

      const peopleSnap = CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 2,
        instructors: [
          CourseMember(
            userId: 'i1',
            firstName: 'Ada',
            lastName: 'L',
            email: 'ada@fcai.edu',
            role: CourseMemberRole.instructor,
          ),
        ],
        students: [
          CourseMember(
            userId: 's1',
            firstName: 'Omar',
            lastName: 'A',
            email: 'omar@fcai.edu',
            role: CourseMemberRole.student,
          ),
          CourseMember(
            userId: 's2',
            firstName: 'Lina',
            lastName: 'B',
            email: 'lina@fcai.edu',
            role: CourseMemberRole.student,
          ),
        ],
      );
      when(() => peopleRepo.getCachedPeopleSync('c1')).thenReturn(
        const CoursePeopleCacheSnapshot(snapshot: peopleSnap, isHydrated: true),
      );
      when(() => calRepo.getCachedCalendarSync('c1')).thenReturn(
        CourseCalendarCacheSnapshot(
          events: [
            CourseCalendarEvent(
              id: 'ev1',
              courseId: 'c1',
              title: 'Lec 1',
              startDateTime: DateTime.utc(2026, 12, 16, 9),
              endDateTime: DateTime.utc(2026, 12, 16, 10),
              eventType: CourseCalendarEventType.lecture,
              source: CourseCalendarEventSource.manual,
              colorHex: '#4A90D9',
            ),
          ],
          isHydrated: true,
        ),
      );

      final workspaceBloc = CourseWorkspaceBloc(
        courseId: 'c1',
        initialTab: CourseWorkspaceTab.announcements,
        repository: repository,
        getCourseDetailUseCase: GetCourseDetailUseCase(repository),
        leaveCourseUseCase: LeaveCourseUseCase(repository),
      );
      final annBloc = AnnouncementsBloc(
        courseId: 'c1',
        repository: annRepo,
        getAnnouncementsUseCase: GetAnnouncementsUseCase(annRepo),
        getAnnouncementDetailUseCase: GetAnnouncementDetailUseCase(annRepo),
        createAnnouncementUseCase: CreateAnnouncementUseCase(annRepo),
        updateAnnouncementUseCase: UpdateAnnouncementUseCase(annRepo),
        deleteAnnouncementUseCase: DeleteAnnouncementUseCase(annRepo),
      );
      final contentBloc = CourseContentBloc(
        courseId: 'c1',
        repository: contentRepo,
        getCourseContentUseCase: GetCourseContentUseCase(contentRepo),
        createModuleUseCase: CreateMaterialModuleUseCase(contentRepo),
        updateModuleUseCase: UpdateMaterialModuleUseCase(contentRepo),
        deleteModuleUseCase: DeleteMaterialModuleUseCase(contentRepo),
        reorderModulesUseCase: ReorderMaterialModulesUseCase(contentRepo),
        uploadMaterialUseCase: UploadCourseMaterialUseCase(contentRepo),
        deleteMaterialUseCase: DeleteCourseMaterialUseCase(contentRepo),
        reorderMaterialsUseCase: ReorderCourseMaterialsUseCase(contentRepo),
      );
      final peopleBloc = CoursePeopleBloc(
        courseId: 'c1',
        repository: peopleRepo,
        getCoursePeopleUseCase: GetCoursePeopleUseCase(peopleRepo),
        respondToEnrollmentUseCase: RespondToEnrollmentUseCase(peopleRepo),
        respondToEnrollmentsBulkUseCase: RespondToEnrollmentsBulkUseCase(
          peopleRepo,
        ),
        manageEnrollmentUseCase: ManageEnrollmentUseCase(peopleRepo),
      );
      final calendarBloc = CourseCalendarBloc(
        courseId: 'c1',
        repository: calRepo,
        getCourseCalendarEventsUseCase: GetCourseCalendarEventsUseCase(calRepo),
        createCourseCalendarEventUseCase: CreateCourseCalendarEventUseCase(
          calRepo,
        ),
        updateCourseCalendarEventUseCase: UpdateCourseCalendarEventUseCase(
          calRepo,
        ),
        deleteCourseCalendarEventUseCase: DeleteCourseCalendarEventUseCase(
          calRepo,
        ),
      );
      addTearDown(() async {
        await workspaceBloc.close();
        await annBloc.close();
        await contentBloc.close();
        await peopleBloc.close();
        await calendarBloc.close();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CourseWorkspaceScreen(
            courseId: 'c1',
            initialTab: CourseWorkspaceTab.announcements,
            bloc: workspaceBloc,
            announcementsBloc: annBloc,
            contentBloc: contentBloc,
            peopleBloc: peopleBloc,
            calendarBloc: calendarBloc,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.descendant(
          of: find.byKey(const Key('workspace_tab_count_announcements')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('workspace_tab_content')),
        120,
        scrollable: find.descendant(
          of: find.byType(CourseWorkspaceTabBar),
          matching: find.byType(Scrollable),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('workspace_tab_count_content')),
          matching: find.text('\u20662\u2069'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('workspace_tab_count_classwork')),
        findsNothing,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('workspace_tab_people')),
        120,
        scrollable: find.descendant(
          of: find.byType(CourseWorkspaceTabBar),
          matching: find.byType(Scrollable),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('workspace_tab_count_people')),
          matching: find.text('\u20663\u2069'),
        ),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('workspace_tab_calendar')),
        120,
        scrollable: find.descendant(
          of: find.byType(CourseWorkspaceTabBar),
          matching: find.byType(Scrollable),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('workspace_tab_count_calendar')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );

      // Zero extra HTTP GETs fired for unvisited Content, People, or Calendar tabs.
      verifyNever(
        () => contentRepo.getModulesWithContent(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
      verifyNever(
        () => peopleRepo.getCoursePeople(
          any(),
          allowWaitlist: any(named: 'allowWaitlist'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
      verifyNever(
        () => calRepo.getCourseEvents(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
    },
  );
}
