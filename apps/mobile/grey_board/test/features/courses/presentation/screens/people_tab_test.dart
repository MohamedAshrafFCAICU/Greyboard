import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_member.dart';
import 'package:grey_board/features/courses/domain/entities/course_people_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_people_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_people_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/manage_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reset_student_device_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollments_bulk_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_people_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_workspace_tab_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockPeopleRepository extends Mock implements ICoursePeopleRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockPeopleRepository peopleRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<CoursePeopleSnapshot> peopleUpdates;
  late StreamController<String> peopleCourseRemoved;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 1,
    allowWaitlist: true,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
    idGenType: StudentIdGenerationType.manual,
  );

  final instructorCourse = creatorCourse.copyWith(
    userRole: CourseUserRole.instructor,
  );
  final archivedCreatorCourse = creatorCourse.copyWith(isArchived: true);

  final sampleSnapshot = CoursePeopleSnapshot(
    courseId: 'c1',
    numberOfStudents: 1,
    instructors: const [
      CourseMember(
        userId: 'inst1',
        firstName: 'Ada',
        lastName: 'Lovelace',
        email: 'ada@fcai.edu',
        role: CourseMemberRole.instructor,
      ),
    ],
    students: const [
      CourseMember(
        userId: 'stu1',
        firstName: 'Omar',
        lastName: 'Ali',
        email: 'omar@fcai.edu',
        studentIdInCourse: '2026001',
        role: CourseMemberRole.student,
      ),
    ],
    pendingRequests: [
      WaitingListRequest(
        userId: 'wait1',
        firstName: 'Nour',
        lastName: 'Hassan',
        email: 'nour@fcai.edu',
        studentIdInCourse: '2026009',
        requestedAt: DateTime.utc(2026, 10, 5),
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const RespondToEnrollmentInput(
        courseId: 'c1',
        userId: 'wait1',
        response: EnrollmentResponseChoice.accept,
      ),
    );
    registerFallbackValue(
      const RespondToEnrollmentsBulkInput(
        courseId: 'c1',
        userIds: ['wait1'],
        response: EnrollmentResponseChoice.reject,
      ),
    );
    registerFallbackValue(
      const ManageEnrollmentInput(
        courseId: 'c1',
        userId: 'stu1',
        action: CoursePeopleAction.remove,
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    peopleRepo = _MockPeopleRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    peopleUpdates = StreamController<CoursePeopleSnapshot>.broadcast();
    peopleCourseRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => peopleRepo.peopleUpdates)
        .thenAnswer((_) => peopleUpdates.stream);
    when(() => peopleRepo.courseRemovedEvents)
        .thenAnswer((_) => peopleCourseRemoved.stream);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await peopleUpdates.close();
    await peopleCourseRemoved.close();
  });

  Future<Widget> buildHarness(
    WidgetTester tester, {
    required CourseDetail course,
    required CoursePeopleSnapshot snapshot,
    String? currentUserId,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(
      () => courseRepo.getCachedCourseDetailSync(
        course.courseId,
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(course);
    when(
      () => courseRepo.getCourseDetail(
        course.courseId,
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));

    when(() => peopleRepo.getCachedPeopleSync(course.courseId)).thenReturn(
      CoursePeopleCacheSnapshot(snapshot: snapshot, isHydrated: true),
    );
    when(
      () => peopleRepo.getCoursePeople(
        course.courseId,
        allowWaitlist: any(named: 'allowWaitlist'),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(snapshot));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: course.courseId,
      initialTab: CourseWorkspaceTab.people,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final peopleBloc = CoursePeopleBloc(
      courseId: course.courseId,
      repository: peopleRepo,
      getCoursePeopleUseCase: GetCoursePeopleUseCase(peopleRepo),
      respondToEnrollmentUseCase: RespondToEnrollmentUseCase(peopleRepo),
      respondToEnrollmentsBulkUseCase: RespondToEnrollmentsBulkUseCase(
        peopleRepo,
      ),
      manageEnrollmentUseCase: ManageEnrollmentUseCase(peopleRepo),
      resetStudentDeviceUseCase: ResetStudentDeviceUseCase(peopleRepo),
    );
    addTearDown(() async {
      await workspaceBloc.close();
      await peopleBloc.close();
      await tester.pump();
    });

    return MaterialApp(
      key: ValueKey(
        'people_${course.courseId}_${course.userRole.name}_${course.isArchived}_${course.allowWaitlist}_${snapshot.pendingRequests.length}_${locale.languageCode}_$textScale',
      ),
      locale: locale,
      theme: buildLightTheme(languageCode: locale.languageCode),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: CourseWorkspaceScreen(
            courseId: course.courseId,
            initialTab: CourseWorkspaceTab.people,
            bloc: workspaceBloc,
            peopleBloc: peopleBloc,
            currentUserId: currentUserId,
          ),
        ),
      ),
    );
  }

  testWidgets(
    'Creator sees full roster actions, search filter, and solid destructive remove dialog',
    (tester) async {
      when(() => peopleRepo.manageEnrollment(any())).thenAnswer(
        (_) async => Right(sampleSnapshot.copyWith(students: const [])),
      );

      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: creatorCourse,
          snapshot: sampleSnapshot,
          currentUserId: 'creator_1',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.text('Omar Ali'), findsOneWidget);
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
          matching: find.text('\u20662\u2069'),
        ),
        findsOneWidget,
      );
      expect(find.text('\u2066(2)\u2069'), findsNothing);
      expect(
        find.byKey(const Key('people_compact_controls_row')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('people_segment_members')),
          matching: find.text('\u20662\u2069'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('people_segment_requests')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('people_search_toggle_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('people_search_bar')), findsNothing);
      expect(find.byKey(const Key('people_member_menu_inst1')), findsOneWidget);
      expect(find.byKey(const Key('people_member_menu_stu1')), findsOneWidget);

      // Morph to search bar, filter by student ID, and collapse via close button.
      await tester.tap(find.byKey(const Key('people_search_toggle_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('people_search_bar')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('people_search_bar')),
        '2026001',
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Ada Lovelace'), findsNothing);
      expect(find.text('Omar Ali'), findsOneWidget);

      await tester.tap(find.byKey(const Key('people_search_close_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('people_search_toggle_button')),
        findsOneWidget,
      );
      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.text('Omar Ali'), findsOneWidget);

      // Test Student remove menu -> solid #DC2626 AppDialog.confirm.
      await tester.tap(find.byKey(const Key('people_member_menu_stu1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('people_promote_stu1')), findsOneWidget);
      expect(find.byKey(const Key('people_remove_stu1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('people_remove_stu1')));
      await tester.pumpAndSettle();
      expect(find.text('Remove Student?'), findsOneWidget);
      final confirmText = tester.widget<Text>(find.text('Remove from Course'));
      expect(confirmText.style?.color, Colors.white);
      final confirmSurface = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Remove from Course'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(confirmSurface.color, AppColors.danger);
      await tester.tap(find.text('Remove from Course'));
      await tester.pumpAndSettle();

      verify(() => peopleRepo.manageEnrollment(any())).called(1);
    },
  );

  testWidgets(
    'Instructor sees (You) tag without self-menu, cannot promote or remove other instructors',
    (tester) async {
      final twoInstructorsSnap = sampleSnapshot.copyWith(
        instructors: const [
          CourseMember(
            userId: 'inst1',
            firstName: 'Ada',
            lastName: 'Lovelace',
            email: 'ada@fcai.edu',
            role: CourseMemberRole.instructor,
          ),
          CourseMember(
            userId: 'inst2',
            firstName: 'Grace',
            lastName: 'Hopper',
            email: 'grace@fcai.edu',
            role: CourseMemberRole.instructor,
          ),
        ],
      );

      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: instructorCourse,
          snapshot: twoInstructorsSnap,
          currentUserId: 'inst1',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('people_you_tag_inst1')), findsOneWidget);
      expect(find.byKey(const Key('people_member_menu_inst1')), findsNothing);
      expect(find.byKey(const Key('people_member_menu_inst2')), findsNothing);
      expect(find.byKey(const Key('people_member_menu_stu1')), findsOneWidget);

      // Student menu only allows Remove (no Promote for Instructor).
      await tester.tap(find.byKey(const Key('people_member_menu_stu1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('people_promote_stu1')), findsNothing);
      expect(find.byKey(const Key('people_remove_stu1')), findsOneWidget);
    },
  );

  testWidgets(
    'Waitlist segment supports monochrome multi-select bulk actions and Arabic RTL',
    (tester) async {
      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: creatorCourse,
          snapshot: sampleSnapshot,
          currentUserId: 'creator_1',
          locale: const Locale('ar'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('people_segment_requests')));
      await tester.pumpAndSettle();
      expect(find.text('Nour Hassan'), findsOneWidget);

      await tester.tap(find.byKey(const Key('people_waitlist_toggle_select')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('people_waitlist_card_wait1')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('people_waitlist_bulk_toolbar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('people_bulk_reject_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('people_bulk_accept_button')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Archived course hides all mutating controls across Members and Requests',
    (tester) async {
      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: archivedCreatorCourse,
          snapshot: sampleSnapshot,
          currentUserId: 'creator_1',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('people_member_menu_inst1')), findsNothing);
      expect(find.byKey(const Key('people_member_menu_stu1')), findsNothing);

      await tester.tap(find.byKey(const Key('people_segment_requests')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('people_waitlist_toggle_select')),
        findsNothing,
      );
      expect(find.byKey(const Key('people_accept_wait1')), findsNothing);
      expect(find.byKey(const Key('people_reject_wait1')), findsNothing);
    },
  );

  testWidgets(
    'Direct search when waitlist is disabled and zero overflow at 1.2x EN/AR',
    (tester) async {
      final noWaitlistCourse = creatorCourse.copyWith(allowWaitlist: false);
      final noPendingSnapshot = sampleSnapshot.copyWith(
        pendingRequests: const [],
      );

      for (final locale in const [Locale('en'), Locale('ar')]) {
        await tester.pumpWidget(
          await buildHarness(
            tester,
            course: noWaitlistCourse,
            snapshot: noPendingSnapshot,
            currentUserId: 'creator_1',
            locale: locale,
            textScale: 1.2,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('people_search_bar')), findsOneWidget);
        expect(find.byKey(const Key('people_segment_members')), findsNothing);
        expect(find.byKey(const Key('people_segment_requests')), findsNothing);
        expect(tester.takeException(), isNull);
      }

      // Verify EN/AR at 1.2x with waitlist toggle pills renders with zero overflow.
      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: creatorCourse,
          snapshot: sampleSnapshot,
          currentUserId: 'creator_1',
          locale: const Locale('ar'),
          textScale: 1.2,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('people_compact_controls_row')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('people_segment_members')),
          matching: find.text('\u20662\u2069'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('people_segment_requests')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Creator sees student bound device badge and triggers Reset Device confirmation',
    (tester) async {
      final boundSnapshot = CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 1,
        instructors: sampleSnapshot.instructors,
        students: [
          CourseMember(
            userId: 'stu1',
            firstName: 'Omar',
            lastName: 'Ali',
            email: 'omar@fcai.edu',
            studentIdInCourse: '2026001',
            role: CourseMemberRole.student,
            hasBoundDevice: true,
            boundDeviceName: 'Pixel 9',
            boundDevicePlatform: 'FlutterAndroid',
            deviceBoundAt: DateTime.utc(2026, 12, 1),
          ),
        ],
      );
      when(
        () => peopleRepo.resetStudentDevice(
          courseId: 'c1',
          studentUserId: 'stu1',
        ),
      ).thenAnswer(
        (_) async => Right(sampleSnapshot.copyWith(pendingRequests: const [])),
      );

      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: creatorCourse,
          snapshot: boundSnapshot,
          currentUserId: 'creator_1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('people_bound_device_stu1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('people_member_menu_stu1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('people_reset_device_stu1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('people_reset_device_stu1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset Device').last);
      await tester.pumpAndSettle();
      verify(
        () => peopleRepo.resetStudentDevice(
          courseId: 'c1',
          studentUserId: 'stu1',
        ),
      ).called(1);

      // Student does NOT see bound device badge on classmates
      await tester.pumpWidget(
        await buildHarness(
          tester,
          course: creatorCourse.copyWith(userRole: CourseUserRole.student),
          snapshot: boundSnapshot,
          currentUserId: 'stu1',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('people_bound_device_stu1')), findsNothing);
    },
  );
}
