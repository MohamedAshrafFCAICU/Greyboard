import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_screen.dart';
import 'package:grey_board/features/courses/data/datasources/course_assignments_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_assignments_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_submissions_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_instructor_submission_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_plagiarism_report_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/grade_assignment_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/publish_assignment_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_plagiarism_status_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/assignment_submissions_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/assignment_submissions_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/components/assignment_submissions_desktop_layout.dart';
import 'package:grey_board/features/courses/presentation/widgets/components/assignment_submissions_tablet_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockAssignmentsRepository extends Mock
    implements ICourseAssignmentsRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockAssignmentsRepository assignmentsRepo;
  late StreamController<CourseAssignmentsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  const instructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG2026',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.instructor,
  );

  const archivedCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG2026',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
    isArchived: true,
  );

  final pastAssignment = CourseAssignment(
    id: 'a1',
    courseId: 'c1',
    title: 'Graph Homework',
    maxPoints: 20,
    dueDate: DateTime.utc(2020, 1, 1),
    status: AssignmentStatus.launched,
    allowLateSubmission: false,
    checkPlagiarism: true,
    isAutoGraded: false,
    attachmentCount: 0,
    submissionCount: 2,
    createdOn: DateTime.utc(2019, 12, 1),
  );

  final futureAssignment = pastAssignment.copyWith(
    dueDate: DateTime.utc(2099, 1, 1),
  );

  final sub1 = AssignmentSubmissionListItem(
    submissionId: 'sub-1',
    studentUserId: 'u1',
    studentName: 'Sara Hassan',
    studentIdInCourse: '202301',
    submissionDate: DateTime.utc(2026, 12, 2, 10),
    isCheated: true,
    grade: 18,
    gradingStatus: GradingStatus.graded,
  );

  final sub2 = AssignmentSubmissionListItem(
    submissionId: 'sub-2',
    studentUserId: 'u2',
    studentName: 'Omar Tarek',
    submissionDate: DateTime.utc(2026, 12, 3, 12),
    isCheated: false,
  );

  final detail2 = InstructorSubmissionDetail(
    submissionId: 'sub-2',
    studentUserId: 'u2',
    studentName: 'Omar Tarek',
    status: AssignmentSubmissionStatus.submitted,
    isLate: true,
    lateDurationMinutes: 15,
    submissionDate: DateTime.utc(2026, 12, 3, 12),
    attachments: [
      SubmissionAttachment(
        id: 'att-1',
        fileName: 'omar_dp.pdf',
        fileExtension: 'pdf',
        fileSize: 2048,
        createdOn: DateTime.utc(2026, 12, 3, 12),
      ),
    ],
    isCheated: false,
  );

  setUpAll(() {
    registerFallbackValue(
      const GradeAssignmentSubmissionInput(
        courseId: 'c1',
        assignmentId: 'a1',
        submissionId: 'sub-2',
        score: 19,
      ),
    );
    registerFallbackValue(
      const UpdatePlagiarismStatusInput(
        courseId: 'c1',
        assignmentId: 'a1',
        submissionId: 'sub-1',
        isCheated: false,
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    assignmentsRepo = _MockAssignmentsRepository();
    updatesController =
        StreamController<CourseAssignmentsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => assignmentsRepo.assignmentsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => assignmentsRepo.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => courseRepo.getCachedCourseDetailSync('c1')).thenReturn(null);
    when(() => assignmentsRepo.getCachedAssignmentsSync('c1')).thenReturn(null);
    when(() => assignmentsRepo.getCachedAssignmentSubmissionsSync('c1', 'a1'))
        .thenReturn(null);
    when(
      () => assignmentsRepo.getCachedSubmissionDetailSync(any(), any(), any()),
    ).thenReturn(null);
    when(
      () => assignmentsRepo.getCachedPlagiarismReportSync(any(), any(), any()),
    ).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  AssignmentSubmissionsBloc buildBloc({
    CourseDetail? course,
    CourseAssignment? assignment,
  }) => AssignmentSubmissionsBloc(
    courseId: 'c1',
    assignmentId: 'a1',
    courseRepository: courseRepo,
    assignmentsRepository: assignmentsRepo,
    getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
    getAssignmentDetailUseCase: GetAssignmentDetailUseCase(assignmentsRepo),
    getAssignmentSubmissionsUseCase: GetAssignmentSubmissionsUseCase(
      assignmentsRepo,
    ),
    getInstructorSubmissionDetailUseCase: GetInstructorSubmissionDetailUseCase(
      assignmentsRepo,
    ),
    gradeSubmissionUseCase: GradeAssignmentSubmissionUseCase(assignmentsRepo),
    publishGradesUseCase: PublishAssignmentGradesUseCase(assignmentsRepo),
    getPlagiarismReportUseCase: GetPlagiarismReportUseCase(assignmentsRepo),
    updatePlagiarismStatusUseCase: UpdatePlagiarismStatusUseCase(
      assignmentsRepo,
    ),
    initialCourse: course,
    initialAssignment: assignment,
  );

  Widget wrapScreen(Widget child, {Size size = const Size(390, 844)}) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        theme: AppTheme.getThemeData(AppThemeMode.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  testWidgets(
    'SubmissionDetailSheet saves grade via Root-Navigator Post-Pop Toast, Publish Grades confirms & updates badge, and attachment opens viewer',
    (tester) async {
      when(() => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'))
          .thenAnswer((_) async => Right([sub1, sub2]));
      when(
        () =>
            assignmentsRepo.getInstructorSubmissionDetail('c1', 'a1', 'sub-2'),
      ).thenAnswer((_) async => Right(detail2));
      when(() => assignmentsRepo.gradeSubmission(any()))
          .thenAnswer((_) async => const Right(unit));
      when(() => assignmentsRepo.publishGrades('c1', 'a1'))
          .thenAnswer((_) async => const Right(unit));

      AttachmentViewerArgs? openedArgs;
      final bloc = buildBloc(
        course: instructorCourse,
        assignment: pastAssignment,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapScreen(
          AssignmentSubmissionsScreen(
            courseId: 'c1',
            assignmentId: 'a1',
            initialCourse: instructorCourse,
            initialAssignment: pastAssignment,
            bloc: bloc,
            onOpenAttachmentOverride: (args) => openedArgs = args,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sara Hassan'), findsOneWidget);
      expect(find.text('Omar Tarek'), findsOneWidget);
      expect(
        find.byKey(const Key('submission_flagged_badge_sub-1')),
        findsOneWidget,
      );

      // Open Omar's submission detail, open attachment, enter valid score & save
      await tester.tap(find.byKey(const Key('submission_grade_btn_sub-2')));
      await tester.pumpAndSettle();
      expect(find.text('\u2066omar_dp.pdf\u2069'), findsOneWidget);

      await tester.tap(find.byKey(const Key('submission_attachment_att-1')));
      await tester.pump();
      expect(openedArgs?.fileName, 'omar_dp.pdf');

      await tester.enterText(
        find.byKey(const Key('submission_detail_score_field')),
        '19.5',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('submission_detail_save_button')));
      await tester.pumpAndSettle();

      verify(
        () => assignmentsRepo.gradeSubmission(
          const GradeAssignmentSubmissionInput(
            courseId: 'c1',
            assignmentId: 'a1',
            submissionId: 'sub-2',
            score: 19.5,
          ),
        ),
      ).called(1);
      final l10n = tester
          .element(find.byType(AssignmentSubmissionsScreen))
          .l10n;
      expect(find.text(l10n.classworkGradeAssignedToast), findsOneWidget);

      // Publish Grades -> confirm dialog -> Published badge shown
      await tester.tap(find.byKey(const Key('submissions_publish_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.classworkPublishGradesAction).last);
      await tester.pumpAndSettle();

      verify(() => assignmentsRepo.publishGrades('c1', 'a1')).called(1);
      expect(
        find.byKey(const Key('submissions_published_badge')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'PlagiarismReportSheet handles 404 calm state, parsed report + raw JSON toggle, pre-deadline lock, and tablet/desktop layouts',
    (tester) async {
      when(() => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'))
          .thenAnswer((_) async => Right([sub1]));
      when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
          .thenAnswer(
            (_) async => const Left(
              ServerFailure(
                'Not ready',
                CourseAssignmentsRemoteDataSourceImpl
                    .plagiarismReportNotReadyErrorCode,
                404,
              ),
            ),
          );

      final preDeadlineBloc = buildBloc(
        course: instructorCourse,
        assignment: futureAssignment,
      );
      addTearDown(preDeadlineBloc.close);

      // Tablet width renders tablet layout + pre-deadline banner + disabled Publish Grades
      await tester.pumpWidget(
        wrapScreen(
          AssignmentSubmissionsScreen(
            courseId: 'c1',
            assignmentId: 'a1',
            initialCourse: instructorCourse,
            initialAssignment: futureAssignment,
            bloc: preDeadlineBloc,
          ),
          size: const Size(800, 1024),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AssignmentSubmissionsTabletLayout), findsOneWidget);
      expect(
        find.byKey(const Key('submissions_pre_deadline_banner')),
        findsOneWidget,
      );
      final publishBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('submissions_publish_button')),
      );
      expect(publishBtn.onPressed, isNull);

      // Pre-deadline grading is open, while Save Grade stays disabled until score changes from 18
      when(
        () =>
            assignmentsRepo.getInstructorSubmissionDetail('c1', 'a1', 'sub-1'),
      ).thenAnswer(
        (_) async => Right(detail2.copyWith(grade: 18, isCheated: true)),
      );
      await tester.tap(find.byKey(const Key('submission_card_sub-1')));
      await tester.pumpAndSettle();
      final saveUnchanged = tester.widget<AppActionButton>(
        find.byKey(const Key('submission_detail_save_button')),
      );
      expect(saveUnchanged.onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('submission_detail_score_field')),
        '19',
      );
      await tester.pump();
      final saveChanged = tester.widget<AppActionButton>(
        find.byKey(const Key('submission_detail_save_button')),
      );
      expect(saveChanged.onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('submission_detail_close_button')));
      await tester.pumpAndSettle();

      // Open Plagiarism Report -> skeleton loader during load -> 404 calm state without Refresh/Check again buttons
      final reportCompleter = Completer<Either<Failure, PlagiarismReport>>();
      when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
          .thenAnswer((_) => reportCompleter.future);

      await tester.tap(
        find.byKey(const Key('submission_plagiarism_btn_sub-1')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.byKey(const Key('plagiarism_report_skeleton')),
        findsOneWidget,
      );

      reportCompleter.complete(
        const Left(
          ServerFailure(
            'Not ready',
            CourseAssignmentsRemoteDataSourceImpl
                .plagiarismReportNotReadyErrorCode,
            404,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = tester
          .element(find.byType(AssignmentSubmissionsScreen))
          .l10n;
      expect(find.text(l10n.classworkReportNotReadyTitle), findsOneWidget);
      expect(
        find.byKey(const Key('plagiarism_check_again_button')),
        findsNothing,
      );
      expect(find.byKey(const Key('plagiarism_refresh_button')), findsNothing);

      await tester.tap(find.byKey(const Key('plagiarism_close_button')));
      await tester.pumpAndSettle();

      // Desktop layout + loaded plagiarism report & raw toggle + archived read-only switch
      when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
          .thenAnswer(
            (_) async => const Right(
              PlagiarismReport(
                id: 'rep-1',
                assignmentSubmissionId: 'sub-1',
                confidence: 0.92,
                category: 'High Similarity',
                riskScore: 0.85,
                reportJson: '{"submissionType":"single","overallRiskLevel":"high","matches":[]}',
                isCheated: true,
              ),
            ),
          );

      final archivedBloc = buildBloc(
        course: archivedCourse,
        assignment: pastAssignment,
      );
      addTearDown(archivedBloc.close);

      await tester.pumpWidget(
        wrapScreen(
          AssignmentSubmissionsScreen(
            key: const ValueKey('archived_desktop'),
            courseId: 'c1',
            assignmentId: 'a1',
            initialCourse: archivedCourse,
            initialAssignment: pastAssignment,
            bloc: archivedBloc,
          ),
          size: const Size(1280, 900),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AssignmentSubmissionsDesktopLayout), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('submission_plagiarism_btn_sub-1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('High Similarity'), findsOneWidget);
      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('plagiarism_cheated_switch')),
      );
      expect(sw.onChanged, isNull); // Read-only when course archived

      await tester.tap(find.byKey(const Key('plagiarism_raw_toggle')));
      await tester.pumpAndSettle();
      expect(find.textContaining('"submissionType": "single"'), findsOneWidget);
      await tester.tap(find.byKey(const Key('plagiarism_close_button')));
      await tester.pumpAndSettle();

      // Archived SubmissionDetailSheet (!canGrade) renders single Close button with 0 layout errors
      when(
        () =>
            assignmentsRepo.getInstructorSubmissionDetail('c1', 'a1', 'sub-1'),
      ).thenAnswer(
        (_) async => Right(detail2.copyWith(grade: 18, isCheated: true)),
      );
      await tester.tap(find.byKey(const Key('submission_card_sub-1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('submission_detail_close_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('submission_detail_save_button')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
