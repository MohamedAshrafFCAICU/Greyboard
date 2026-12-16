import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/models/paginated_result.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_header_badge.dart';
import 'package:grey_board/features/courses/domain/entities/course_cache_snapshot.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_summary.dart';
import 'package:grey_board/features/courses/domain/entities/cover_image_upload_input.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_input.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_result.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_archived_courses_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_enrolled_courses_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_public_courses_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/join_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/archived_courses_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/create_course_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/join_course_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/archived_courses_screen.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/screens/courses_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_card.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_created_dialog.dart';
import 'package:grey_board/features/courses/presentation/widgets/create_course_sheet.dart';
import 'package:grey_board/features/courses/presentation/widgets/join_course_dialogs.dart';
import 'package:grey_board/features/courses/presentation/widgets/join_course_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late StreamController<List<CourseSummary>> enrolledUpdates;
  late StreamController<List<CourseSummary>> archivedUpdates;

  const activeCourses = [
    CourseSummary(
      courseId: 'c1',
      courseName: 'Algorithms & Data Structures',
      courseCode: 'CS 201',
      description: 'Graphs, dynamic programming, and complexity analysis.',
      numberOfStudentsEnrolled: 48,
      creatorName: 'Dr. Tarek',
      userRole: CourseUserRole.creator,
    ),
    CourseSummary(
      courseId: 'c2',
      courseName: 'Distributed Systems',
      courseCode: 'CS 410',
      description: 'Consensus protocols and fault-tolerant storage.',
      numberOfStudentsEnrolled: 32,
      creatorName: 'Dr. Salma',
      userRole: CourseUserRole.student,
    ),
  ];

  const archivedCourses = [
    CourseSummary(
      courseId: 'a1',
      courseName: 'Computer Architecture',
      courseCode: 'CS 220',
      numberOfStudentsEnrolled: 75,
      creatorName: 'Dr. Karim',
      userRole: CourseUserRole.student,
      isArchived: true,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(const CreateCourseInput(courseName: 'Fallback'));
    registerFallbackValue(const JoinCourseInput(generatedCode: 'ABC12345'));
  });

  setUp(() {
    repository = _MockCourseRepository();
    enrolledUpdates = StreamController<List<CourseSummary>>.broadcast();
    archivedUpdates = StreamController<List<CourseSummary>>.broadcast();

    when(() => repository.enrolledCoursesUpdates)
        .thenAnswer((_) => enrolledUpdates.stream);
    when(() => repository.archivedCoursesUpdates)
        .thenAnswer((_) => archivedUpdates.stream);
    when(() => repository.courseDetailUpdates)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.getCachedCourseDetailSync(
        any(),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(
      const CourseDetail(
        courseId: 'c1',
        courseName: 'Algorithms & Data Structures',
        courseCode: 'CS 201',
        generatedCode: 'ALG12345',
        numberOfStudentsEnrolled: 48,
        allowWaitlist: false,
        visibility: CourseVisibility.private,
        userRole: CourseUserRole.creator,
      ),
    );
    when(
      () => repository.getCourseDetail(
        any(),
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer(
      (_) async => const Right(
        CourseDetail(
          courseId: 'c1',
          courseName: 'Algorithms & Data Structures',
          courseCode: 'CS 201',
          generatedCode: 'ALG12345',
          numberOfStudentsEnrolled: 48,
          allowWaitlist: false,
          visibility: CourseVisibility.private,
          userRole: CourseUserRole.creator,
        ),
      ),
    );
    when(() => repository.getCachedEnrolledSync()).thenReturn(
      const CourseCacheSnapshot(items: activeCourses, isHydrated: true),
    );
    when(() => repository.getCachedArchivedSync()).thenReturn(
      const CourseCacheSnapshot(items: archivedCourses, isHydrated: true),
    );
    when(
      () => repository.getEnrolledCourses(
        search: any(named: 'search'),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => const Right(activeCourses));
    when(
      () => repository.getArchivedCourses(
        search: any(named: 'search'),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => const Right(archivedCourses));
  });

  tearDown(() async {
    await enrolledUpdates.close();
    await archivedUpdates.close();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget wrapWithRouter({
    required Widget home,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/courses',
      routes: [
        GoRoute(
          path: '/courses',
          builder: (_, _) => Scaffold(body: home),
        ),
        GoRoute(
          path: '/courses/:courseId',
          builder: (_, state) {
            final cid = state.pathParameters['courseId'] ?? '';
            return CourseWorkspaceScreen(
              courseId: cid,
              bloc: CourseWorkspaceBloc(
                courseId: cid,
                repository: repository,
                getCourseDetailUseCase: GetCourseDetailUseCase(repository),
                leaveCourseUseCase: LeaveCourseUseCase(repository),
              ),
            );
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.getThemeData(
        AppThemeMode.light,
        languageCode: locale.languageCode,
      ),
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    );
  }

  testWidgets(
    'CoursesScreen renders search row + button, chooser, and navigates to /courses/:id on tap',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final bloc = CoursesBloc(
        repository: repository,
        getEnrolledCoursesUseCase: GetEnrolledCoursesUseCase(repository),
      );

      await tester.pumpWidget(wrapWithRouter(home: CoursesScreen(bloc: bloc)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('courses_search_bar')), findsOneWidget);
      expect(
        find.byKey(const Key('courses_add_action_button')),
        findsOneWidget,
      );
      expect(find.byType(CourseCard), findsNWidgets(2));

      // Tap + opens chooser modal with Create Course and Join Course
      await tester.tap(find.byKey(const Key('courses_add_action_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('courses_action_create')), findsOneWidget);
      expect(find.byKey(const Key('courses_action_join')), findsOneWidget);

      // Dismiss chooser modal and tap a CourseCard -> navigates to workspace stub
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('course_card_c1')));
      await tester.pumpAndSettle();

      expect(find.byType(CourseWorkspaceScreen), findsOneWidget);
      expect(find.text('Algorithms & Data Structures'), findsWidgets);
    },
  );

  testWidgets(
    'ArchivedCoursesScreen renders cleanly in Arabic RTL at 1.2x text scale',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final bloc = ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: GetArchivedCoursesUseCase(repository),
      );

      await tester.pumpWidget(
        wrapWithRouter(
          home: ArchivedCoursesScreen(bloc: bloc),
          locale: const Locale('ar'),
          textScale: 1.2,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const Key('archived_courses_search_bar')),
        findsOneWidget,
      );
      expect(find.text('Computer Architecture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CoursesScreen renders 2-col tablet and desktop layouts without overflow',
    (tester) async {
      for (final size in [const Size(768, 1024), const Size(1280, 900)]) {
        setViewport(tester, size);
        final bloc = CoursesBloc(
          repository: repository,
          getEnrolledCoursesUseCase: GetEnrolledCoursesUseCase(repository),
        );
        await tester.pumpWidget(
          wrapWithRouter(home: CoursesScreen(bloc: bloc)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(CourseCard), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'CreateCourseSheet 2-step flow, cover clearing, Arabic numerals, and Step-1 jump-back on server error',
    (tester) async {
      setViewport(tester, const Size(420, 900));
      addTearDown(tester.pump);

      var callCount = 0;
      when(() => repository.createCourse(any())).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          return const Left(
            ValidationFailure(
              'Validation failed',
              fieldErrors: {
                'CourseName': ['Course name already exists.'],
              },
            ),
          );
        }
        return const Right(
          CreateCourseResult(
            courseId: 'c_new',
            courseName: 'Machine Learning',
            generatedCode: 'ML2026XY',
          ),
        );
      });

      final cubit = CreateCourseCubit(
        createCourseUseCase: CreateCourseUseCase(repository),
      );

      CreateCourseResult? poppedResult;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(420, 900)),
          child: MaterialApp(
            theme: AppTheme.getThemeData(AppThemeMode.light),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('open_create_sheet_btn'),
                  onPressed: () async {
                    poppedResult = await CreateCourseSheet.show(
                      context,
                      cubit: cubit,
                      pickCoverImage: () async => CoverImageUploadInput(
                        filePath: '/tmp/cover.png',
                        fileName: 'cover.png',
                        bytes: Uint8List.fromList([
                          0x89,
                          0x50,
                          0x4E,
                          0x47,
                          0x0D,
                          0x0A,
                          0x1A,
                          0x0A,
                        ]),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_create_sheet_btn')));
      await tester.pumpAndSettle();

      // Enter Step 1 fields & switch cover mode
      await tester.enterText(
        find.byKey(const Key('create_course_name_field')),
        'Machine Learning',
      );
      await tester.tap(find.byKey(const Key('create_course_cover_mode_url')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('create_course_cover_url_field')),
        'https://example.com/ml.png',
      );
      // Picking a file clears URL mode text; switching back to URL clears picked file
      await tester.tap(
        find.byKey(const Key('create_course_cover_mode_upload')),
      );
      await tester.pumpAndSettle();

      // Advance to Step 2
      await tester.ensureVisible(
        find.byKey(const Key('create_course_continue_button')),
      );
      await tester.tap(find.byKey(const Key('create_course_continue_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('create_course_max_students_field')),
        findsOneWidget,
      );

      // Enter Eastern Arabic digits for MaxStudents
      await tester.enterText(
        find.byKey(const Key('create_course_max_students_field')),
        '٦٠',
      );

      // Toggle allowDownloads switch on Step 2
      await tester.ensureVisible(
        find.byKey(const Key('create_course_allow_downloads_switch')),
      );
      await tester.tap(
        find.byKey(const Key('create_course_allow_downloads_switch')),
      );
      await tester.pump();

      // Scroll cleanly past bottom clip boundary before tapping Submit
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('create_course_submit_button')),
      );
      await tester.tap(find.byKey(const Key('create_course_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('create_course_name_field')), findsOneWidget);
      expect(find.text('Course name already exists.'), findsOneWidget);

      // Continue back to Step 2 and submit again -> succeeds & pops CreateCourseResult
      await tester.ensureVisible(
        find.byKey(const Key('create_course_continue_button')),
      );
      await tester.tap(find.byKey(const Key('create_course_continue_button')));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('create_course_submit_button')),
      );
      await tester.tap(find.byKey(const Key('create_course_submit_button')));
      await tester.pumpAndSettle();

      expect(poppedResult?.generatedCode, equals('ML2026XY'));
      final submittedInput =
          verify(() => repository.createCourse(captureAny())).captured.last
              as CreateCourseInput;
      expect(submittedInput.allowDownloads, isTrue);
    },
  );

  testWidgets(
    'JoinCourseSheet handles public join -> StudentIdRequiredFailure dialog -> Waitlisted pop',
    (tester) async {
      setViewport(tester, const Size(420, 900));
      addTearDown(tester.pump);

      when(
        () => repository.getPublicCourses(
          search: null,
          pageIndex: 1,
          pageSize: 10,
        ),
      ).thenAnswer(
        (_) async => const Right(
          PaginatedResult<CourseSummary>(
            items: [
              CourseSummary(
                courseId: 'pub1',
                courseName: 'Cloud Computing',
                numberOfStudentsEnrolled: 24,
                creatorName: 'Dr. Youssef',
              ),
            ],
            pageIndex: 1,
            pageSize: 10,
            totalCount: 1,
            totalPages: 1,
            hasPreviousPage: false,
            hasNextPage: false,
          ),
        ),
      );
      when(() => repository.joinCourse(const JoinCourseInput(courseId: 'pub1')))
          .thenAnswer((_) async => const Left(StudentIdRequiredFailure()));
      when(
        () => repository.joinCourse(
          const JoinCourseInput(
            courseId: 'pub1',
            studentIdInCourse: '20219999',
          ),
        ),
      ).thenAnswer(
        (_) async => const Right(
          JoinCourseResult(
            courseId: 'pub1',
            courseName: 'Cloud Computing',
            status: JoinCourseStatus.waitlisted,
            studentIdInCourse: '20219999',
          ),
        ),
      );

      final joinBloc = JoinCourseBloc(
        getPublicCoursesUseCase: GetPublicCoursesUseCase(repository),
        joinCourseUseCase: JoinCourseUseCase(repository),
      );

      JoinCourseResult? popped;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(420, 900)),
          child: MaterialApp(
            theme: AppTheme.getThemeData(AppThemeMode.light),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('open_join_sheet_btn'),
                  onPressed: () async {
                    popped = await JoinCourseSheet.show(
                      context,
                      bloc: joinBloc,
                    );
                  },
                  child: const Text('Join'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_join_sheet_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Cloud Computing'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('public_course_join_btn_pub1')),
      );
      await tester.pumpAndSettle();

      // Student ID dialog opens while sheet stays open
      expect(find.byKey(const Key('join_student_id_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('join_student_id_field')),
        '20219999',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(popped?.isWaitlisted, isTrue);
      expect(popped?.courseName, equals('Cloud Computing'));
    },
  );

  testWidgets(
    'CoursesScreen search bar and + button share >= 52dp equal height and flush edges in EN and AR',
    (tester) async {
      setViewport(tester, const Size(390, 844));

      for (final locale in const [Locale('en'), Locale('ar')]) {
        final bloc = CoursesBloc(
          repository: repository,
          getEnrolledCoursesUseCase: GetEnrolledCoursesUseCase(repository),
        );
        await tester.pumpWidget(
          wrapWithRouter(
            home: CoursesScreen(bloc: bloc),
            locale: locale,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final searchRect = tester.getRect(
          find.byKey(const Key('courses_search_bar')),
        );
        final addRect = tester.getRect(
          find.byKey(const Key('courses_add_action_button')),
        );

        expect(searchRect.height, greaterThanOrEqualTo(52.0));
        expect(addRect.height, greaterThanOrEqualTo(52.0));
        expect(searchRect.height, closeTo(addRect.height, 0.5));
        expect(searchRect.top, closeTo(addRect.top, 0.5));
        expect(searchRect.bottom, closeTo(addRect.bottom, 0.5));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'CourseCreatedDialog renders solid hero check circle above title, copies join code, and navigates on Go to Course',
    (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<dynamic, dynamic>;
              copiedText = args['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      bool? goToCourse;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('open_created_dialog_btn'),
                onPressed: () async {
                  goToCourse = await CourseCreatedDialog.show(
                    context,
                    result: const CreateCourseResult(
                      courseId: 'c_created',
                      courseName: 'Distributed Systems',
                      generatedCode: 'DS998877',
                    ),
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_created_dialog_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(AppHeaderBadge), findsNothing);
      final checkIconFinder = find.byIcon(AppIcons.check);
      expect(checkIconFinder, findsOneWidget);
      final iconWidget = tester.widget<Icon>(checkIconFinder);
      expect(iconWidget.color, equals(Colors.white));

      final heroContainer = tester
          .widgetList<Container>(find.byType(Container))
          .firstWhere((c) {
            final deco = c.decoration;
            return deco is BoxDecoration &&
                deco.shape == BoxShape.circle &&
                deco.color == AppColors.success;
          });
      expect(heroContainer, isNotNull);

      final iconTop = tester.getTopLeft(checkIconFinder).dy;
      final titleTop = tester.getTopLeft(find.text('Course Created!')).dy;
      expect(iconTop, lessThan(titleTop));

      await tester.tap(
        find.byKey(const Key('course_created_copy_code_button')),
      );
      await tester.pump();
      expect(copiedText, equals('DS998877'));

      await tester.tap(find.text('Go to Course'));
      await tester.pumpAndSettle();
      expect(goToCourse, isTrue);
    },
  );

  testWidgets(
    'showWaitlistConfirmationDialog renders solid warning hero circle without AppHeaderBadge',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('open_waitlist_dialog_btn'),
                onPressed: () {
                  showWaitlistConfirmationDialog(
                    context,
                    courseName: 'Cloud Computing',
                  );
                },
                child: const Text('Show Waitlist'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_waitlist_dialog_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(AppHeaderBadge), findsNothing);
      final waitlistIconFinder = find.byIcon(AppIcons.waitlist);
      expect(waitlistIconFinder, findsOneWidget);
      expect(
        tester.widget<Icon>(waitlistIconFinder).color,
        equals(Colors.white),
      );

      final heroContainer = tester
          .widgetList<Container>(find.byType(Container))
          .firstWhere((c) {
            final deco = c.decoration;
            return deco is BoxDecoration &&
                deco.shape == BoxShape.circle &&
                deco.color == AppColors.warning;
          });
      expect(heroContainer, isNotNull);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ArchivedCoursesScreen shows Creator Unarchive menu -> confirm dialog -> dispatches unarchiveCourse, and hides it for Student',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      const mixedArchived = [
        CourseSummary(
          courseId: 'arch_creator',
          courseName: 'Distributed Systems',
          numberOfStudentsEnrolled: 40,
          creatorName: 'Dr. Tarek',
          userRole: CourseUserRole.creator,
          isArchived: true,
        ),
        CourseSummary(
          courseId: 'arch_student',
          courseName: 'Compiler Design',
          numberOfStudentsEnrolled: 55,
          creatorName: 'Dr. Salma',
          userRole: CourseUserRole.student,
          isArchived: true,
        ),
      ];
      when(
        () => repository.getArchivedCourses(search: null, forceRefresh: false),
      ).thenAnswer((_) async => const Right(mixedArchived));
      when(() => repository.unarchiveCourse('arch_creator')).thenAnswer(
        (_) async => const Right(
          CourseDetail(
            courseId: 'arch_creator',
            courseName: 'Distributed Systems',
            generatedCode: 'DS01',
            numberOfStudentsEnrolled: 40,
            allowWaitlist: false,
            visibility: CourseVisibility.public,
            userRole: CourseUserRole.creator,
            isArchived: false,
          ),
        ),
      );

      final bloc = ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: GetArchivedCoursesUseCase(repository),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapWithRouter(home: ArchivedCoursesScreen(bloc: bloc)),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final creatorCard = find.byKey(
        const ValueKey('course_card_arch_creator'),
      );
      final studentCard = find.byKey(
        const ValueKey('course_card_arch_student'),
      );
      expect(creatorCard, findsOneWidget);
      expect(studentCard, findsOneWidget);

      // Student card must not render overflow menu trigger
      expect(
        find.descendant(
          of: studentCard,
          matching: find.byType(PopupMenuButton<String>),
        ),
        findsNothing,
      );

      // Creator card renders overflow menu -> Unarchive Course -> AppDialog.confirm
      final creatorMenu = find.descendant(
        of: creatorCard,
        matching: find.byType(PopupMenuButton<String>),
      );
      expect(creatorMenu, findsOneWidget);
      await tester.tap(creatorMenu);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('archived_course_unarchive_arch_creator')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unarchive Course').last);
      await tester.pumpAndSettle();

      verify(() => repository.unarchiveCourse('arch_creator')).called(1);
    },
  );
}
