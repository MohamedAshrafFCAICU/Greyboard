import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/app_lifecycle_notifier.dart';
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
import 'package:grey_board/features/courses/presentation/bloc/quiz_take_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/quiz_take_state.dart';
import 'package:grey_board/features/courses/presentation/utils/quiz_proctoring_recorder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockQuizzesRepository extends Mock implements ICourseQuizzesRepository {}

class _FakeProctoringRecorder implements IQuizProctoringRecorder {
  @override
  bool isInitialized = false;

  @override
  bool isRecording = false;

  bool throwPermissionDenied = false;
  int initializeCalls = 0;
  int startRecordingCalls = 0;
  int stopCalls = 0;
  int discardCalls = 0;
  int disposeCalls = 0;
  String? recordedPath = '/tmp/greyboard_quiz_proctoring/fake.mp4';

  @override
  Future<void> initializeFrontCamera() async {
    initializeCalls++;
    if (throwPermissionDenied) {
      throw const QuizProctoringException(
        QuizRecorderErrorKind.permissionDenied,
      );
    }
    isInitialized = true;
  }

  @override
  Future<void> startVideoOnlyRecording() async {
    startRecordingCalls++;
    isRecording = true;
  }

  @override
  Future<String?> stopAndGetVideoPath() async {
    stopCalls++;
    isRecording = false;
    return recordedPath;
  }

  @override
  Future<void> discardAndDeleteTempFile() async {
    discardCalls++;
    isRecording = false;
    recordedPath = null;
  }

  @override
  Widget buildPreview(BuildContext context) => const SizedBox.shrink();

  @override
  Future<void> dispose() async {
    disposeCalls++;
    isRecording = false;
    isInitialized = false;
  }
}

void main() {
  late _MockCourseRepository courseRepository;
  late _MockQuizzesRepository quizzesRepository;
  late AppLifecycleNotifier lifecycleNotifier;
  late _FakeProctoringRecorder recorder;
  late DateTime fakeNowUtc;

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'ABC123',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: true,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
  );

  CourseQuiz makeQuiz({bool proctored = true, int durationMinutes = 10}) =>
      CourseQuiz(
        id: 'q1',
        courseId: 'c1',
        title: 'Midterm Quiz',
        startDateTime: fakeNowUtc.subtract(const Duration(minutes: 1)),
        durationMinutes: durationMinutes,
        totalPoints: 20,
        numberOfQuestions: 2,
        quizType: QuizType.both,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: proctored,
        status: QuizStatus.launched,
        displayStatus: QuizDisplayStatus.active,
        submissionStatus: QuizSubmissionStatus.pending,
        createdOn: fakeNowUtc.subtract(const Duration(days: 1)),
      );

  QuizDetail makeDetail({bool proctored = true, int durationMinutes = 10}) =>
      QuizDetail(
        summary: makeQuiz(
          proctored: proctored,
          durationMinutes: durationMinutes,
        ),
        randomizeQuestions: false,
        showCorrectAnswers: false,
        questions: const [
          QuizQuestion(
            id: 'qq1',
            orderIndex: 0,
            questionType: QuizQuestionType.mcq,
            points: 10,
            questionText: 'Pick A',
            options: [
              QuizOption(id: 'o1', orderIndex: 0, optionText: 'A'),
              QuizOption(id: 'o2', orderIndex: 1, optionText: 'B'),
            ],
          ),
          QuizQuestion(
            id: 'qq2',
            orderIndex: 1,
            questionType: QuizQuestionType.written,
            points: 10,
            questionText: 'Explain',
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
    fakeNowUtc = DateTime.utc(2026, 12, 16, 12, 0, 0);
    courseRepository = _MockCourseRepository();
    quizzesRepository = _MockQuizzesRepository();
    lifecycleNotifier = AppLifecycleNotifier();
    recorder = _FakeProctoringRecorder();
  });

  tearDown(() {
    lifecycleNotifier.dispose();
  });

  QuizTakeBloc buildBloc() => QuizTakeBloc(
    courseId: 'c1',
    quizId: 'q1',
    courseRepository: courseRepository,
    quizzesRepository: quizzesRepository,
    getCourseDetailUseCase: GetCourseDetailUseCase(courseRepository),
    getCourseQuizzesUseCase: GetCourseQuizzesUseCase(quizzesRepository),
    getQuizDetailUseCase: GetQuizDetailUseCase(quizzesRepository),
    submitQuizUseCase: SubmitQuizUseCase(quizzesRepository),
    recorder: recorder,
    lifecycleNotifier: lifecycleNotifier,
    nowUtc: () => fakeNowUtc,
  );

  test('Proctored quiz stops at consent gate without camera/questions, ignores lifecycle before active, and terminates + wipes on background', () async {
    final summary = makeQuiz(proctored: true);
    final detail = makeDetail(proctored: true);

    when(
      () => quizzesRepository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(detail));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(
      QuizTakeStarted(initialCourse: studentCourse, initialQuiz: summary),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.status, QuizTakeStatus.consentRequired);
    expect(recorder.initializeCalls, 0);
    verifyNever(
      () => quizzesRepository.getQuizDetail(
        any(),
        any(),
        forceRefresh: any(named: 'forceRefresh'),
        useRamCache: any(named: 'useRamCache'),
      ),
    );

    // Background transition during consentRequired MUST NOT terminate
    lifecycleNotifier.handleLifecycleState(AppLifecycleState.inactive);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state.status, QuizTakeStatus.consentRequired);
    lifecycleNotifier.handleLifecycleState(AppLifecycleState.resumed);

    // Accept consent -> initializes camera, starts video recording, loads questions
    bloc.add(const QuizTakeConsentAccepted());
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(bloc.state.status, QuizTakeStatus.active);
    expect(bloc.state.isRecordingActive, isTrue);
    expect(recorder.initializeCalls, 1);
    expect(recorder.startRecordingCalls, 1);
    expect(bloc.state.detail, detail);

    bloc.add(
      const QuizTakeMcqAnswerSelected(questionId: 'qq1', optionIndex: 0),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    // Background transition while active terminates immediately & wipes RAM + temp file
    lifecycleNotifier.handleLifecycleState(AppLifecycleState.paused);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.status, QuizTakeStatus.terminatedCheating);
    expect(bloc.state.detail, isNull);
    expect(bloc.state.mcqAnswers, isEmpty);
    expect(recorder.discardCalls, 1);
  });

  test('Wall-clock expiry auto-submits answered items, cleans temp video on submit and error', () async {
    final summary = makeQuiz(proctored: true, durationMinutes: 5);
    final detail = makeDetail(proctored: true, durationMinutes: 5);

    when(
      () => quizzesRepository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(detail));
    when(() => quizzesRepository.submitQuiz(any()))
        .thenAnswer((_) async => const Right(unit));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(
      QuizTakeStarted(initialCourse: studentCourse, initialQuiz: summary),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    bloc.add(const QuizTakeConsentAccepted());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    bloc.add(
      const QuizTakeMcqAnswerSelected(questionId: 'qq1', optionIndex: 1),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    // Jump wall clock past endAtUtc
    fakeNowUtc = fakeNowUtc.add(const Duration(minutes: 6));
    bloc.add(const QuizTakeTimerTicked());
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(bloc.state.status, QuizTakeStatus.submitted);
    expect(bloc.state.wasAutoSubmitted, isTrue);
    expect(bloc.state.detail, isNull);
    expect(recorder.stopCalls, 1);
    expect(recorder.discardCalls, greaterThanOrEqualTo(1));

    final captured =
        verify(() => quizzesRepository.submitQuiz(captureAny())).captured.single
            as SubmitQuizInput;
    expect(captured.answers.length, 1);
    expect(captured.answers.single.questionId, 'qq1');
    expect(captured.answers.single.chosenOptionIndex, 1);
    expect(captured.videoFilePath, isNotNull);
  });

  test('Timeout with 0 answered questions transitions cleanly to timeExpiredEmpty without invalid POST', () async {
    final summary = makeQuiz(proctored: true, durationMinutes: 5);
    final detail = makeDetail(proctored: true, durationMinutes: 5);

    when(
      () => quizzesRepository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(detail));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(
      QuizTakeStarted(initialCourse: studentCourse, initialQuiz: summary),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    bloc.add(const QuizTakeConsentAccepted());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    fakeNowUtc = fakeNowUtc.add(const Duration(minutes: 6));
    bloc.add(const QuizTakeTimerTicked());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.status, QuizTakeStatus.timeExpiredEmpty);
    expect(bloc.state.detail, isNull);
    expect(recorder.discardCalls, greaterThanOrEqualTo(1));
    verifyNever(() => quizzesRepository.submitQuiz(any()));
  });

  test('Failed submit still deletes temp video in finally block', () async {
    final summary = makeQuiz(proctored: true, durationMinutes: 10);
    final detail = makeDetail(proctored: true, durationMinutes: 10);

    when(
      () => quizzesRepository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(detail));
    when(() => quizzesRepository.submitQuiz(any()))
        .thenAnswer((_) async => const Left(NetworkFailure('Offline')));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(
      QuizTakeStarted(initialCourse: studentCourse, initialQuiz: summary),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    bloc.add(const QuizTakeConsentAccepted());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(
      const QuizTakeMcqAnswerSelected(questionId: 'qq1', optionIndex: 0),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    bloc.add(const QuizTakeSubmitRequested());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(recorder.discardCalls, greaterThanOrEqualTo(1));
    expect(bloc.state.status, QuizTakeStatus.active);
    expect(bloc.state.inlineNoticeCode, 'SUBMIT_FAILED');
  });
}
