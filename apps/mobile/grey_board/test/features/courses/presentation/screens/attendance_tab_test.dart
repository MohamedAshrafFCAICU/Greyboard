import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/snackbar_utils.dart';
import 'package:grey_board/features/courses/data/datasources/course_attendance_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_attendance_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/add_student_attendance_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_attendance_topic_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/generate_attendance_qr_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_attendance_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/publish_attendance_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/remove_attendance_scan_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/scan_attendance_code_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_attendance_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/attendance_check_in_sheet.dart';
import 'package:grey_board/features/courses/presentation/widgets/attendance_qr_scanner_view.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_workspace_tab_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockAttendanceRepository extends Mock
    implements ICourseAttendanceRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockAttendanceRepository attendanceRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<CourseAttendanceSnapshot> attendanceUpdates;
  late StreamController<String> attendanceCourseRemoved;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
  );

  final studentCourse = creatorCourse.copyWith(
    userRole: CourseUserRole.student,
  );
  final archivedCreatorCourse = creatorCourse.copyWith(isArchived: true);
  final archivedStudentCourse = studentCourse.copyWith(isArchived: true);

  const instructorSnapshot = CourseAttendanceSnapshot(
    courseId: 'c1',
    isStudentView: false,
    topics: [
      AttendanceTopic(
        id: 'a1',
        topicName: 'Lecture 1',
        totalNumberOfAttendedStudents: 1,
        totalPoints: 5,
        scans: [
          AttendanceScan(
            scanId: 's1',
            studentUserId: 'u1',
            studentIdInCourse: 'S2026001',
            studentFullName: 'Omar Ali',
          ),
        ],
      ),
    ],
  );

  const studentSnapshot = CourseAttendanceSnapshot(
    courseId: 'c1',
    isStudentView: true,
    studentRecords: [
      StudentAttendanceRecord(
        attendanceId: 'a1',
        gradeItemId: 'g1',
        topicName: 'Lecture 1',
        totalPoints: 5,
        score: 5,
        hasAttended: true,
      ),
      StudentAttendanceRecord(
        attendanceId: 'a2',
        gradeItemId: 'g2',
        topicName: 'Lecture 2',
        totalPoints: 5,
        score: null,
        hasAttended: false,
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const GenerateAttendanceQrInput(
        courseId: 'c1',
        topicName: 'Lecture 2',
        durationInMinutes: 15,
        expectedNumberOfStudents: 30,
        points: 5,
      ),
    );
    registerFallbackValue(
      const AddStudentAttendanceInput(
        courseId: 'c1',
        attendanceId: 'a1',
        studentIdInCourse: 'S999',
      ),
    );
    registerFallbackValue(
      const RemoveAttendanceScanInput(
        courseId: 'c1',
        attendanceId: 'a1',
        scanId: 's1',
      ),
    );
    registerFallbackValue(
      const DeleteAttendanceTopicInput(courseId: 'c1', attendanceId: 'a1'),
    );
    registerFallbackValue(
      const ScanAttendanceCodeInput(courseId: 'c1', code: 'ABCD2345'),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    attendanceRepo = _MockAttendanceRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    attendanceUpdates = StreamController<CourseAttendanceSnapshot>.broadcast();
    attendanceCourseRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => attendanceRepo.attendanceUpdates)
        .thenAnswer((_) => attendanceUpdates.stream);
    when(() => attendanceRepo.courseRemovedEvents)
        .thenAnswer((_) => attendanceCourseRemoved.stream);
    when(
      () => attendanceRepo.getCachedAttendanceSync(
        'c1',
        isStudentView: any(named: 'isStudentView'),
      ),
    ).thenReturn(null);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await attendanceUpdates.close();
    await attendanceCourseRemoved.close();
    SnackBarUtils.hide(immediate: true);
  });

  Future<void> pumpAttendanceWorkspace(
    WidgetTester tester, {
    required CourseDetail course,
    required CourseAttendanceSnapshot snapshot,
    Locale locale = const Locale('en'),
    ThemeData? theme,
    double textScale = 1.0,
    AttendanceCameraScannerBuilder? attendanceCameraScannerBuilder,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final isStudent = course.userRole == CourseUserRole.student;
    when(
      () => courseRepo.getCachedCourseDetailSync(
        'c1',
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(course);
    when(
      () => courseRepo.getCourseDetail(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));
    when(
      () => attendanceRepo.getCachedAttendanceSync(
        'c1',
        isStudentView: isStudent,
      ),
    ).thenReturn(
      CourseAttendanceCacheSnapshot(snapshot: snapshot, isHydrated: true),
    );
    when(
      () => attendanceRepo.getCourseAttendance(
        'c1',
        isStudentView: isStudent,
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(snapshot));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: 'c1',
      initialTab: CourseWorkspaceTab.attendance,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final attendanceBloc = CourseAttendanceBloc(
      courseId: 'c1',
      initialIsStudentView: isStudent,
      repository: attendanceRepo,
      getCourseAttendanceUseCase: GetCourseAttendanceUseCase(attendanceRepo),
      generateAttendanceQrUseCase: GenerateAttendanceQrUseCase(attendanceRepo),
      addStudentAttendanceUseCase: AddStudentAttendanceUseCase(attendanceRepo),
      removeAttendanceScanUseCase: RemoveAttendanceScanUseCase(attendanceRepo),
      deleteAttendanceTopicUseCase: DeleteAttendanceTopicUseCase(
        attendanceRepo,
      ),
      publishAttendanceGradesUseCase: PublishAttendanceGradesUseCase(
        attendanceRepo,
      ),
      scanAttendanceCodeUseCase: ScanAttendanceCodeUseCase(attendanceRepo),
    );
    addTearDown(() async {
      await workspaceBloc.close();
      await attendanceBloc.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: theme ?? buildLightTheme(languageCode: locale.languageCode),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: CourseWorkspaceScreen(
          courseId: 'c1',
          initialTab: CourseWorkspaceTab.attendance,
          bloc: workspaceBloc,
          attendanceBloc: attendanceBloc,
          attendanceCameraScannerBuilder: attendanceCameraScannerBuilder,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets(
    'Instructor tab renders count pill, expands topic, and opens white-quiet-zone QR dialog on generate',
    (tester) async {
      when(() => attendanceRepo.generateQrCode(any())).thenAnswer(
        (_) async => Right((
          qr: GeneratedAttendanceQr(
            qrCodeId: 'qr1',
            generatedCode: 'ABCD2345',
            expiresAtUtc: DateTime.now().toUtc().add(
              const Duration(minutes: 15),
            ),
            durationInMinutes: 15,
            attendanceId: 'a2',
            topicName: 'Lecture 2',
          ),
          snapshot: instructorSnapshot,
        )),
      );

      await pumpAttendanceWorkspace(
        tester,
        course: creatorCourse,
        snapshot: instructorSnapshot,
        theme: buildOledTheme(),
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('workspace_tab_attendance')),
        120,
        scrollable: find.descendant(
          of: find.byType(CourseWorkspaceTabBar),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('workspace_tab_count_attendance')),
        findsOneWidget,
      );
      expect(find.text('Lecture 1'), findsOneWidget);
      expect(
        find.byKey(const Key('attendance_generate_qr_fab')),
        findsOneWidget,
      );

      // Expand topic card to view student scan row
      await tester.tap(find.byKey(const Key('attendance_topic_header_a1')));
      await tester.pumpAndSettle();
      expect(find.text('Omar Ali'), findsOneWidget);

      // Open Generate QR sheet
      await tester.tap(find.byKey(const Key('attendance_generate_qr_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('attendance_topic_name_field')),
        'Lecture 2',
      );
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('attendance_points_field')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('attendance_duration_field')),
        '15',
      );
      await tester.enterText(
        find.byKey(const Key('attendance_expected_students_field')),
        '30',
      );
      await tester.enterText(
        find.byKey(const Key('attendance_points_field')),
        '5',
      );
      await tester.ensureVisible(
        find.byKey(const Key('attendance_generate_qr_submit')),
      );
      await tester.tap(find.byKey(const Key('attendance_generate_qr_submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // QR display dialog rendered with pure white quiet zone even in OLED theme
      final quietZone = tester.widget<Container>(
        find.byKey(const Key('attendance_qr_quiet_zone')),
      );
      final decoration = quietZone.decoration! as BoxDecoration;
      expect(decoration.color, const Color(0xFFFFFFFF));
      expect(find.byKey(const Key('attendance_qr_code_text')), findsOneWidget);
    },
  );

  testWidgets(
    'Add Student sheet surfaces inline 404 error without revoking course',
    (tester) async {
      when(() => attendanceRepo.addStudentManually(any())).thenAnswer(
        (_) async => const Left(
          ServerFailure(
            'No accepted student found',
            CourseAttendanceRemoteDataSourceImpl.studentNotFoundCode,
            404,
          ),
        ),
      );

      await pumpAttendanceWorkspace(
        tester,
        course: creatorCourse,
        snapshot: instructorSnapshot,
      );

      await tester.tap(find.byKey(const Key('attendance_topic_header_a1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('attendance_add_student_btn_a1')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('attendance_add_student_btn_a1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('attendance_add_student_id_field')),
        'S999',
      );
      await tester.tap(find.byKey(const Key('attendance_add_student_submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const Key('attendance_add_student_error')),
        findsOneWidget,
      );
      expect(find.text('CourseWorkspaceScreen'), findsNothing);
    },
  );

  testWidgets(
    'Student tab renders published records and submits 8-char code check-in in Arabic RTL',
    (tester) async {
      when(() => attendanceRepo.scanCode(any()))
          .thenAnswer((_) async => const Right(unit));

      await pumpAttendanceWorkspace(
        tester,
        course: studentCourse,
        snapshot: studentSnapshot,
        locale: const Locale('ar'),
        textScale: 1.2,
        attendanceCameraScannerBuilder: (
          context, {
          required isSubmitting,
          required onCodeDetected,
          required onSwitchToManual,
        }) => const SizedBox(key: Key('fake_qr_scanner'), height: 220),
      );

      expect(
        find.byKey(const Key('attendance_student_card_g1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('attendance_student_card_g2')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('attendance_checkin_fab')), findsOneWidget);

      await tester.tap(find.byKey(const Key('attendance_checkin_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake_qr_scanner')), findsOneWidget);

      // Switch from Scan QR to Enter Code; scanner unmounts immediately
      await tester.tap(find.byKey(const Key('attendance_mode_enter_code')));
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('fake_qr_scanner')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('attendance_checkin_code_field')),
        'abcd2345',
      );
      await tester.tap(find.byKey(const Key('attendance_checkin_submit')));
      await tester.pumpAndSettle();

      verify(
        () => attendanceRepo.scanCode(
          const ScanAttendanceCodeInput(courseId: 'c1', code: 'ABCD2345'),
        ),
      ).called(1);
      final arL10n = await AppLocalizations.delegate.load(const Locale('ar'));
      expect(find.text(arL10n.attendanceCheckInSuccessToast), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Scan QR mode detects 8-char code, dispatches check-in, pops sheet, and shows toast at 1.2x EN',
    (tester) async {
      when(() => attendanceRepo.scanCode(any()))
          .thenAnswer((_) async => const Right(unit));

      await pumpAttendanceWorkspace(
        tester,
        course: studentCourse,
        snapshot: studentSnapshot,
        locale: const Locale('en'),
        textScale: 1.2,
        attendanceCameraScannerBuilder:
            (
              context, {
              required isSubmitting,
              required onCodeDetected,
              required onSwitchToManual,
            }) => Column(
              key: const Key('fake_qr_scanner'),
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  key: const Key('fake_scan_emit_btn'),
                  onPressed: isSubmitting
                      ? null
                      : () => onCodeDetected('QRSN8899'),
                  child: const Text('Emit QR'),
                ),
              ],
            ),
      );

      await tester.tap(find.byKey(const Key('attendance_checkin_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake_qr_scanner')), findsOneWidget);

      // Switch to Enter Code and back to Scan QR to verify 220ms toggle
      await tester.tap(find.byKey(const Key('attendance_mode_enter_code')));
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('fake_qr_scanner')), findsNothing);
      expect(
        find.byKey(const Key('attendance_checkin_code_field')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('attendance_mode_scan_qr')));
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('fake_qr_scanner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('fake_scan_emit_btn')));
      await tester.pumpAndSettle();

      verify(
        () => attendanceRepo.scanCode(
          const ScanAttendanceCodeInput(courseId: 'c1', code: 'QRSN8899'),
        ),
      ).called(1);
      final enL10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(enL10n.attendanceCheckInSuccessToast), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Scanner fallback CTA switches cleanly to Enter Code mode and payload extractor parses valid codes',
    (tester) async {
      expect(
        AttendanceQrScannerView.extractAttendanceCode(' abcd2345 '),
        'ABCD2345',
      );
      expect(
        AttendanceQrScannerView.extractAttendanceCode('{"code":"xy123456"}'),
        'XY123456',
      );
      expect(
        AttendanceQrScannerView.extractAttendanceCode(
          'https://greyboard.com/scan?code=zz998877',
        ),
        'ZZ998877',
      );
      expect(
        AttendanceQrScannerView.extractAttendanceCode('not-a-code'),
        isNull,
      );

      await pumpAttendanceWorkspace(
        tester,
        course: studentCourse,
        snapshot: studentSnapshot,
        attendanceCameraScannerBuilder:
            (
              context, {
              required isSubmitting,
              required onCodeDetected,
              required onSwitchToManual,
            }) => Column(
              key: const Key('fake_scanner_fallback'),
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  key: const Key('attendance_scanner_manual_fallback_btn'),
                  onPressed: onSwitchToManual,
                  child: const Text('Enter code manually'),
                ),
              ],
            ),
      );

      await tester.tap(find.byKey(const Key('attendance_checkin_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake_scanner_fallback')), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('attendance_scanner_manual_fallback_btn')),
      );
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('fake_scanner_fallback')), findsNothing);
      expect(
        find.byKey(const Key('attendance_checkin_code_field')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Published topic renders Published badge, omits Publish Grades menu item, and Add Student shows toast after pop',
    (tester) async {
      const publishedSnapshot = CourseAttendanceSnapshot(
        courseId: 'c1',
        isStudentView: false,
        topics: [
          AttendanceTopic(
            id: 'a1',
            topicName: 'Lecture 1',
            totalNumberOfAttendedStudents: 1,
            totalPoints: 5,
            isPublished: true,
          ),
        ],
      );
      when(() => attendanceRepo.addStudentManually(any()))
          .thenAnswer((_) async => const Right(publishedSnapshot));

      await pumpAttendanceWorkspace(
        tester,
        course: creatorCourse,
        snapshot: publishedSnapshot,
      );

      expect(
        find.byKey(const Key('attendance_published_badge_a1')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('attendance_topic_menu_a1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('attendance_publish_grades_a1')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('attendance_delete_topic_a1')),
        findsOneWidget,
      );

      // Dismiss menu before expanding topic
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('attendance_topic_header_a1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('attendance_add_student_btn_a1')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('attendance_add_student_btn_a1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('attendance_add_student_id_field')),
        'S999',
      );
      await tester.tap(find.byKey(const Key('attendance_add_student_submit')));
      await tester.pumpAndSettle();

      final enL10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(enL10n.attendanceStudentAddedToast), findsOneWidget);
    },
  );

  testWidgets(
    'Archived course hides attendance FABs for both Instructor and Student',
    (tester) async {
      await pumpAttendanceWorkspace(
        tester,
        course: archivedCreatorCourse,
        snapshot: instructorSnapshot,
      );
      expect(find.byKey(const Key('attendance_generate_qr_fab')), findsNothing);
      expect(find.byKey(const Key('attendance_topic_menu_a1')), findsNothing);

      await pumpAttendanceWorkspace(
        tester,
        course: archivedStudentCourse,
        snapshot: studentSnapshot,
      );
      expect(find.byKey(const Key('attendance_checkin_fab')), findsNothing);
    },
  );
}
