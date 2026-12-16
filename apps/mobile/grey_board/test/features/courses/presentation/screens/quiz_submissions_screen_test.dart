import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/features/courses/data/datasources/course_quizzes_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/quiz_grading_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/quiz_submission.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_quiz_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/quiz_submissions_usecases.dart';
import 'package:grey_board/features/courses/presentation/bloc/quiz_submissions_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/quiz_submissions_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/components/quiz_submissions_desktop_layout.dart';
import 'package:grey_board/features/courses/presentation/widgets/components/quiz_submissions_tablet_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepo extends Mock implements ICourseRepository {}

class _MockQuizzesRepo extends Mock implements ICourseQuizzesRepository {}

// 1x1 transparent PNG
final Uint8List _validPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  late _MockCourseRepo courseRepo;
  late _MockQuizzesRepo quizzesRepo;
  late StreamController<CourseQuizzesCacheUpdate> updates;
  late StreamController<String> removed;

  const instructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG26',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.instructor,
  );

  const archivedCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG26',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
    isArchived: true,
  );

  final proctoredQuiz = CourseQuiz(
    id: 'q1',
    courseId: 'c1',
    title: 'Midterm Quiz',
    startDateTime: DateTime.utc(2026, 12, 1, 10),
    durationMinutes: 30,
    totalPoints: 15,
    numberOfQuestions: 2,
    quizType: QuizType.both,
    enableAutoGradingForWrittenQuestions: false,
    enableCheatDetection: true,
    status: QuizStatus.ended,
    createdOn: DateTime.utc(2026, 11, 20),
  );

  final sub1 = QuizSubmissionListItem(
    submissionId: 'sub-1',
    studentFullName: 'Sara Hassan',
    studentIdInCourse: '202301',
    submissionDateTime: DateTime.utc(2026, 12, 1, 10, 20),
    gradingStatus: GradingStatus.pending,
  );

  final sub2 = QuizSubmissionListItem(
    submissionId: 'sub-2',
    studentFullName: 'Omar Tarek',
    studentIdInCourse: '202302',
    submissionDateTime: DateTime.utc(2026, 12, 1, 10, 25),
    gradingStatus: GradingStatus.graded,
  );

  final detail1 = QuizSubmissionDetail(
    submissionId: 'sub-1',
    studentFullName: 'Sara Hassan',
    studentIdInCourse: '202301',
    submissionDateTime: DateTime.utc(2026, 12, 1, 10, 20),
    totalScore: 5,
    quizTotalPoints: 15,
    gradingStatus: GradingStatus.pending,
    questions: const [
      QuizSubmissionQuestion(
        questionId: 'qq1',
        orderIndex: 0,
        questionType: QuizQuestionType.mcq,
        points: 5,
        questionText: '2+2?',
        correctOptionIndex: 1,
        options: [
          QuizSubmissionOption(
            optionId: 'o1',
            orderIndex: 0,
            optionText: '3',
            isCorrect: false,
          ),
          QuizSubmissionOption(
            optionId: 'o2',
            orderIndex: 1,
            optionText: '4',
            isCorrect: true,
          ),
        ],
        studentAnswer: QuizSubmissionAnswer(
          answerId: 'ans-1',
          chosenOptionIndex: 1,
          isCorrect: true,
          score: 5,
        ),
        score: 5,
      ),
      QuizSubmissionQuestion(
        questionId: 'qq2',
        orderIndex: 1,
        questionType: QuizQuestionType.written,
        points: 10,
        questionText: 'Explain BFS',
        correctAnswer: 'Queue traversal',
        studentAnswer: QuizSubmissionAnswer(
          answerId: 'ans-2',
          textAnswer: 'Uses a queue',
        ),
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const GradeQuizQuestionAnswerInput(
        courseId: 'c1',
        quizId: 'q1',
        submissionId: 'sub-1',
        answerId: 'ans-2',
        score: 8,
      ),
    );
    registerFallbackValue(
      const GradeQuizSubmissionInput(
        courseId: 'c1',
        quizId: 'q1',
        submissionId: 'sub-1',
        score: 14,
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepo();
    quizzesRepo = _MockQuizzesRepo();
    updates = StreamController<CourseQuizzesCacheUpdate>.broadcast();
    removed = StreamController<String>.broadcast();
    when(() => quizzesRepo.quizzesUpdates).thenAnswer((_) => updates.stream);
    when(() => quizzesRepo.courseRemovedEvents)
        .thenAnswer((_) => removed.stream);
    when(() => quizzesRepo.clearProctoringSessionCaches(any(), any()))
        .thenReturn(null);
    when(() => courseRepo.getCachedCourseDetailSync('c1'))
        .thenReturn(instructorCourse);
    when(() => quizzesRepo.getCachedQuizzesSync('c1')).thenReturn(
      CourseQuizzesCacheSnapshot(quizzes: [proctoredQuiz], isHydrated: true),
    );
    when(() => quizzesRepo.getCachedQuizSubmissionsSync('c1', 'q1'))
        .thenReturn(null);
    when(
      () => quizzesRepo.getCachedQuizSubmissionDetailSync(any(), any(), any()),
    ).thenReturn(null);
    when(() => quizzesRepo.getCachedCheatingReportSync(any(), any(), any()))
        .thenReturn(null);
    when(() => quizzesRepo.getCachedViolationCapturesSync(any(), any(), any()))
        .thenReturn(null);
    when(() => quizzesRepo.getQuizSubmissions('c1', 'q1', forceRefresh: false))
        .thenAnswer((_) async => Right([sub1, sub2]));
  });

  tearDown(() async {
    await updates.close();
    await removed.close();
  });

  QuizSubmissionsBloc buildBloc({
    CourseDetail? initialCourse,
    CourseQuiz? initialQuiz,
  }) => QuizSubmissionsBloc(
    courseId: 'c1',
    quizId: 'q1',
    courseRepository: courseRepo,
    quizzesRepository: quizzesRepo,
    getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
    getQuizDetailUseCase: GetQuizDetailUseCase(quizzesRepo),
    getQuizSubmissionsUseCase: GetQuizSubmissionsUseCase(quizzesRepo),
    getQuizSubmissionDetailUseCase: GetQuizSubmissionDetailUseCase(quizzesRepo),
    gradeQuestionAnswerUseCase: GradeQuizQuestionAnswerUseCase(quizzesRepo),
    gradeQuizSubmissionUseCase: GradeQuizSubmissionUseCase(quizzesRepo),
    publishQuizGradesUseCase: PublishQuizGradesUseCase(quizzesRepo),
    getCheatingDetectionReportUseCase: GetCheatingDetectionReportUseCase(
      quizzesRepo,
    ),
    getViolationCapturesUseCase: GetViolationCapturesUseCase(quizzesRepo),
    getViolationCaptureBytesUseCase: GetViolationCaptureBytesUseCase(
      quizzesRepo,
    ),
    initialCourse: initialCourse ?? instructorCourse,
    initialQuiz: initialQuiz ?? proctoredQuiz,
  );

  Widget wrapScreen(
    QuizSubmissionsBloc bloc, {
    Key? screenKey,
    CourseDetail? initialCourse,
    CourseQuiz? initialQuiz,
  }) => MaterialApp(
    theme: buildLightTheme(languageCode: 'en'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: QuizSubmissionsScreen(
      key: screenKey,
      courseId: 'c1',
      quizId: 'q1',
      initialCourse: initialCourse ?? instructorCourse,
      initialQuiz: initialQuiz ?? proctoredQuiz,
      bloc: bloc,
    ),
  );

  testWidgets(
    'renders mobile, tablet, and desktop layouts cleanly and hides Proctoring when disabled',
    (tester) async {
      final nonProctored = proctoredQuiz.copyWith(enableCheatDetection: false);
      final bloc = buildBloc(initialQuiz: nonProctored);
      addTearDown(bloc.close);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapScreen(bloc, initialQuiz: nonProctored));
      await tester.pumpAndSettle();

      expect(find.text('Sara Hassan'), findsOneWidget);
      expect(find.text('Omar Tarek'), findsOneWidget);
      expect(find.byKey(const Key('quiz_proctoring_btn_sub-1')), findsNothing);

      // Filter Pending
      await tester.tap(
        find.byKey(const Key('quiz_submissions_filter_pending')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sara Hassan'), findsOneWidget);
      expect(find.text('Omar Tarek'), findsNothing);

      // Tablet breakpoint
      tester.view.physicalSize = const Size(768, 1024);
      await tester.pumpAndSettle();
      expect(find.byType(QuizSubmissionsTabletLayout), findsOneWidget);

      // Desktop breakpoint
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      expect(find.byType(QuizSubmissionsDesktopLayout), findsOneWidget);
    },
  );

  testWidgets(
    'detail sheet grades written answer inline without popping and saves overall override on pop',
    (tester) async {
      when(
        () => quizzesRepo.getQuizSubmissionDetail(
          'c1',
          'q1',
          'sub-1',
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => Right(detail1));
      when(() => quizzesRepo.gradeQuestionAnswer(any()))
          .thenAnswer((_) async => const Right(unit));
      when(() => quizzesRepo.gradeQuizSubmission(any()))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapScreen(bloc));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quiz_submission_card_sub-1')));
      await tester.pumpAndSettle();

      expect(find.text('Uses a queue'), findsOneWidget);

      // Save overall button starts disabled when unchanged
      var saveOverallBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_detail_save_overall_button')),
      );
      expect(saveOverallBtn.onPressed, isNull);

      // Enter written score -> saves inline & keeps sheet open
      await tester.enterText(
        find.byKey(const Key('quiz_answer_score_field_qq2')),
        '8',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('quiz_answer_save_btn_qq2')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz_answer_save_btn_qq2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quiz_overall_score_field')), findsOneWidget);
      verify(() => quizzesRepo.gradeQuestionAnswer(any())).called(1);

      // Enter overall score -> enables Save Grade -> pops sheet
      await tester.enterText(
        find.byKey(const Key('quiz_overall_score_field')),
        '14',
      );
      await tester.pump();
      saveOverallBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_detail_save_overall_button')),
      );
      expect(saveOverallBtn.onPressed, isNotNull);

      await tester.ensureVisible(
        find.byKey(const Key('quiz_detail_save_overall_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('quiz_detail_save_overall_button')),
      );
      await tester.pumpAndSettle();

      verify(() => quizzesRepo.gradeQuizSubmission(any())).called(1);
      expect(find.byKey(const Key('quiz_overall_score_field')), findsNothing);
    },
  );

  testWidgets(
    'CheatingReportSheet shows calm 404 state and renders 200 OK report with Violation Captures',
    (tester) async {
      when(
        () => quizzesRepo.getCheatingDetectionReport(
          'c1',
          'q1',
          'sub-1',
          forceRefresh: false,
        ),
      ).thenAnswer(
        (_) async => const Left(
          ServerFailure(
            'Not found',
            CourseQuizzesRemoteDataSourceImpl.cheatingReportNotReadyErrorCode,
            404,
          ),
        ),
      );

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(wrapScreen(bloc));
      await tester.pumpAndSettle();

      // Open proctoring sheet (404 state)
      await tester.tap(find.byKey(const Key('quiz_proctoring_btn_sub-1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('cheating_report_not_ready')),
        findsOneWidget,
      );
      expect(find.text('Report Not Ready Yet'), findsOneWidget);

      // Close sheet
      await tester.tap(find.byKey(const Key('cheating_report_close_button')));
      await tester.pumpAndSettle();

      // Now stub 200 OK + captures
      const report = CheatingDetectionReport(
        submissionId: 'sub-1',
        studentFullName: 'Sara Hassan',
        riskScore: 75,
        suspiciousBehavior: '[{"type":"GAZE_AWAY","count":3}]',
        detectedObjects: '[{"video_time": 12.0, "objects": ["cell phone"]}]',
        reportJson: '{"summary":{"total_violations":3,"frames_processed":100},"violations":[{"type":"GAZE_AWAY","timestamp":"00:00:12.000"}]}',
      );
      const capture = ViolationCaptureItem(
        fileName: 'sub-1_GAZE_AWAY_001.png',
        violationType: 'GAZE_AWAY',
        fileSizeBytes: 68,
        downloadUrl: '/api/courses/c1/quizzes/q1/violation-captures/sub-1_GAZE_AWAY_001.png',
      );
      when(
        () => quizzesRepo.getCheatingDetectionReport(
          'c1',
          'q1',
          'sub-1',
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => const Right(report));
      when(
        () => quizzesRepo.getViolationCaptures(
          'c1',
          'q1',
          'sub-1',
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => const Right([capture]));
      when(
        () => quizzesRepo.getViolationCaptureBytes(
          'c1',
          'q1',
          'sub-1_GAZE_AWAY_001.png',
        ),
      ).thenAnswer((_) async => Right(_validPngBytes));

      await tester.tap(find.byKey(const Key('quiz_proctoring_btn_sub-1')));
      await tester.pumpAndSettle();

      expect(find.text('\u206675\u2069 / \u2066100\u2069'), findsOneWidget);
      expect(
        find.byKey(const Key('violation_capture_tile_sub-1_GAZE_AWAY_001.png')),
        findsOneWidget,
      );
      expect(find.byType(Image), findsOneWidget);
    },
  );

  testWidgets(
    'Publish Grades confirms and swaps to Published badge; Archived course locks mutations',
    (tester) async {
      when(() => quizzesRepo.publishQuizGrades('c1', 'q1'))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(wrapScreen(bloc));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('quiz_submissions_publish_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Publish Quiz Grades?'), findsOneWidget);

      await tester.tap(find.text('Publish Grades').last);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('quiz_submissions_published_badge')),
        findsOneWidget,
      );

      // Archived course disables Publish Grades
      final archivedBloc = buildBloc(initialCourse: archivedCourse);
      addTearDown(archivedBloc.close);
      await tester.pumpWidget(
        wrapScreen(
          archivedBloc,
          screenKey: const ValueKey('archived_quiz_submissions_screen'),
          initialCourse: archivedCourse,
        ),
      );
      await tester.pumpAndSettle();

      final pubBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_submissions_publish_button')),
      );
      expect(pubBtn.onPressed, isNull);
    },
  );
}
