import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/services/app_lifecycle_notifier.dart';
import 'package:grey_board/core/services/window_security_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/media_url_resolver.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_quizzes_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_quiz_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/submit_quiz_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/quiz_take_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/quiz_take_screen.dart';
import 'package:grey_board/features/courses/presentation/utils/quiz_proctoring_recorder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockQuizzesRepository extends Mock implements ICourseQuizzesRepository {}

class _MockWindowSecurityService extends Mock
    implements WindowSecurityService {}

class _FakeRecorder implements IQuizProctoringRecorder {
  @override
  bool isInitialized = false;

  @override
  bool isRecording = false;

  bool denyPermission = false;
  bool disposed = false;

  @override
  Future<void> initializeFrontCamera() async {
    if (denyPermission) {
      throw const QuizProctoringException(
        QuizRecorderErrorKind.permissionDenied,
      );
    }
    isInitialized = true;
  }

  @override
  Future<void> startVideoOnlyRecording() async {
    isRecording = true;
  }

  @override
  Future<String?> stopAndGetVideoPath() async {
    isRecording = false;
    return '/tmp/fake.mp4';
  }

  @override
  Future<void> discardAndDeleteTempFile() async {
    isRecording = false;
  }

  @override
  Widget buildPreview(BuildContext context) => const ColoredBox(
    key: Key('fake_camera_preview'),
    color: Color(0xFF0F1117),
  );

  @override
  Future<void> dispose() async {
    disposed = true;
    isRecording = false;
  }
}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockQuizzesRepository quizRepo;
  late _MockWindowSecurityService windowSecurity;
  late AppLifecycleNotifier lifecycle;
  late _FakeRecorder recorder;

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'ABC123',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: true,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
  );

  final quizSummary = CourseQuiz(
    id: 'q1',
    courseId: 'c1',
    title: 'Proctored Midterm',
    startDateTime: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
    durationMinutes: 30,
    totalPoints: 20,
    numberOfQuestions: 1,
    quizType: QuizType.mcqOnly,
    enableAutoGradingForWrittenQuestions: false,
    enableCheatDetection: true,
    status: QuizStatus.launched,
    displayStatus: QuizDisplayStatus.active,
    submissionStatus: QuizSubmissionStatus.pending,
    createdOn: DateTime.utc(2026, 12, 1),
  );

  final quizDetail = QuizDetail(
    summary: quizSummary,
    randomizeQuestions: false,
    showCorrectAnswers: false,
    questions: const [
      QuizQuestion(
        id: 'qq1',
        orderIndex: 0,
        questionType: QuizQuestionType.mcq,
        points: 20,
        questionText: 'Pick Raft',
        options: [
          QuizOption(id: 'o1', orderIndex: 0, optionText: 'Raft'),
          QuizOption(id: 'o2', orderIndex: 1, optionText: 'Other'),
        ],
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const SubmitQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        answers: [QuizAnswerInput(questionId: 'qq1', chosenOptionIndex: 0)],
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    quizRepo = _MockQuizzesRepository();
    windowSecurity = _MockWindowSecurityService();
    lifecycle = AppLifecycleNotifier();
    recorder = _FakeRecorder();

    when(() => windowSecurity.acquireSecureScreen(any()))
        .thenAnswer((_) async {});
    when(() => windowSecurity.releaseSecureScreen(any()))
        .thenAnswer((_) async {});
  });

  tearDown(() {
    lifecycle.dispose();
  });

  QuizTakeBloc buildBloc() => QuizTakeBloc(
    courseId: 'c1',
    quizId: 'q1',
    courseRepository: courseRepo,
    quizzesRepository: quizRepo,
    getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
    getCourseQuizzesUseCase: GetCourseQuizzesUseCase(quizRepo),
    getQuizDetailUseCase: GetQuizDetailUseCase(quizRepo),
    submitQuizUseCase: SubmitQuizUseCase(quizRepo),
    recorder: recorder,
    lifecycleNotifier: lifecycle,
  );

  Widget wrapScreen(Widget child, {Locale locale = const Locale('en')}) =>
      MaterialApp(
        locale: locale,
        theme: AppTheme.getThemeData(AppThemeMode.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.2)),
          child: child!,
        ),
        home: child,
      );

  testWidgets(
    'Single consent screen -> accept starts video pill -> PopScope asks confirmation -> submit succeeds',
    (tester) async {
      when(
        () => quizRepo.getQuizDetail(
          'c1',
          'q1',
          forceRefresh: true,
          useRamCache: false,
        ),
      ).thenAnswer((_) async => Right(quizDetail));
      when(() => quizRepo.submitQuiz(any()))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapScreen(
          QuizTakeScreen(
            courseId: 'c1',
            quizId: 'q1',
            initialCourse: studentCourse,
            initialQuiz: quizSummary,
            bloc: bloc,
            windowSecurityService: windowSecurity,
            mediaUrlResolver: const MediaUrlResolver(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Consent view visible first
      expect(
        find.byKey(const Key('quiz_proctoring_consent_card')),
        findsOneWidget,
      );
      verify(() => windowSecurity.acquireSecureScreen('quiz_take:q1'))
          .called(1);

      // Accept consent -> live recording pill & question visible
      final confirmBtn = find.byKey(const Key('quiz_consent_confirm_button'));
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quiz_take_recording_pill')), findsOneWidget);
      expect(find.byKey(const Key('quiz_take_question_qq1')), findsOneWidget);

      // Toggle preview inside pill
      await tester.tap(find.byKey(const Key('quiz_take_recording_toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);

      // Back attempt triggers destructive exit confirm; cancel stays in quiz
      await tester.tap(find.byIcon(AppIcons.arrowBack));
      await tester.pumpAndSettle();
      final cancelTxt = tester.element(find.byType(QuizTakeScreen)).l10n.cancel;
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(cancelTxt),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_take_question_qq1')), findsOneWidget);

      // Select answer & submit cleanly
      final optBtn = find.byKey(const Key('quiz_take_opt_qq1_0'));
      await tester.ensureVisible(optBtn);
      await tester.tap(optBtn);
      await tester.pump();
      final submitBtn = find.byKey(const Key('quiz_take_submit_button'));
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quiz_take_submitted_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Camera permission denial aborts cleanly in Arabic RTL at 1.2x without entering quiz',
    (tester) async {
      recorder.denyPermission = true;
      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapScreen(
          QuizTakeScreen(
            courseId: 'c1',
            quizId: 'q1',
            initialCourse: studentCourse,
            initialQuiz: quizSummary,
            bloc: bloc,
            windowSecurityService: windowSecurity,
            mediaUrlResolver: const MediaUrlResolver(),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      final confirmBtn = find.byKey(const Key('quiz_consent_confirm_button'));
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quiz_take_error_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
