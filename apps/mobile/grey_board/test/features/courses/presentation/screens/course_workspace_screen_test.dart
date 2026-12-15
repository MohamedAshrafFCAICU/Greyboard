import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/entities/delete_course_options.dart';
import 'package:grey_board/features/courses/domain/entities/offline_vault_entities.dart';
import 'package:grey_board/features/courses/domain/entities/update_course_input.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_offline_vault_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_offline_vault_cubit.dart';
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
}
