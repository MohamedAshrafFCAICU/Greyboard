import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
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
import 'package:grey_board/features/courses/presentation/bloc/quiz_submissions_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/quiz_submissions_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepo extends Mock implements ICourseRepository {}

class _MockQuizzesRepo extends Mock implements ICourseQuizzesRepository {}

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

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG26',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
  );

  final quiz = CourseQuiz(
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
        studentAnswer: QuizSubmissionAnswer(
          answerId: 'ans-2',
          textAnswer: 'Uses FIFO queue',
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
    when(
      () => quizzesRepo.getCachedQuizzesSync('c1'),
    ).thenReturn(CourseQuizzesCacheSnapshot(quizzes: [quiz], isHydrated: true));
    when(() => quizzesRepo.getCachedQuizSubmissionsSync('c1', 'q1'))
        .thenReturn(null);
    when(
      () => quizzesRepo.getCachedQuizSubmissionDetailSync(any(), any(), any()),
    ).thenReturn(null);
    when(() => quizzesRepo.getCachedCheatingReportSync(any(), any(), any()))
        .thenReturn(null);
    when(() => quizzesRepo.getCachedViolationCapturesSync(any(), any(), any()))
        .thenReturn(null);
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
    initialCourse: initialCourse,
    initialQuiz: initialQuiz,
  );

  group('QuizSubmissionsBloc', () {
    test('seeds synchronously at 0ms when RAM cache has submissions', () {
      when(() => quizzesRepo.getCachedQuizSubmissionsSync('c1', 'q1'))
          .thenReturn([sub1, sub2]);
      final bloc = buildBloc();
      expect(bloc.state.status, QuizSubmissionsStatus.loaded);
      expect(bloc.state.submissions, [sub1, sub2]);
      expect(bloc.state.gradedCount, 1);
      expect(bloc.state.pendingCount, 1);
      bloc.close();
      verify(() => quizzesRepo.clearProctoringSessionCaches('c1', 'q1'))
          .called(1);
    });

    blocTest<QuizSubmissionsBloc, QuizSubmissionsState>(
      'blocks students with nonInstructorForbidden immediately',
      setUp: () {
        when(() => courseRepo.getCachedCourseDetailSync('c1'))
            .thenReturn(studentCourse);
      },
      build: buildBloc,
      act: (b) => b.add(const QuizSubmissionsStarted()),
      expect: () => [
        isA<QuizSubmissionsState>().having(
          (s) => s.nonInstructorForbidden,
          'nonInstructorForbidden',
          isTrue,
        ),
      ],
    );

    blocTest<QuizSubmissionsBloc, QuizSubmissionsState>(
      'loads submissions, grades written answer inline, overrides overall score, and publishes',
      setUp: () {
        when(
          () => quizzesRepo.getQuizSubmissions('c1', 'q1', forceRefresh: false),
        ).thenAnswer((_) async => Right([sub1, sub2]));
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
        when(() => quizzesRepo.publishQuizGrades('c1', 'q1'))
            .thenAnswer((_) async => const Right(unit));
      },
      build: buildBloc,
      act: (b) async {
        b.add(const QuizSubmissionsStarted());
        await Future<void>.delayed(Duration.zero);
        b.add(const QuizSubmissionDetailRequested('sub-1'));
        await Future<void>.delayed(Duration.zero);
        b.add(
          const QuizAnswerGradeSubmitted(
            submissionId: 'sub-1',
            answerId: 'ans-2',
            score: 8,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        b.add(
          const QuizOverallGradeSubmitted(submissionId: 'sub-1', score: 14),
        );
        await Future<void>.delayed(Duration.zero);
        b.add(const QuizGradesPublishRequested());
      },
      verify: (b) {
        expect(b.state.submissions.length, 2);
        expect(b.state.selectedDetail?.totalScore, 14);
        expect(b.state.selectedDetail?.isGraded, isTrue);
        expect(b.state.publishSuccess, isTrue);
        expect(b.state.isPublished, isTrue);
      },
    );

    blocTest<QuizSubmissionsBloc, QuizSubmissionsState>(
      'cheating report handles 404 without fetching captures and loads captures on 200 OK',
      setUp: () {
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
      },
      build: buildBloc,
      act: (b) => b.add(const QuizCheatingReportRequested('sub-1')),
      verify: (b) {
        expect(b.state.reportNotReady, isTrue);
        expect(b.state.cheatingReport, isNull);
        verifyNever(
          () => quizzesRepo.getViolationCaptures(any(), any(), any()),
        );
      },
    );

    blocTest<QuizSubmissionsBloc, QuizSubmissionsState>(
      'cheating report 200 OK loads violation captures & auth-gated image bytes',
      setUp: () {
        const report = CheatingDetectionReport(
          submissionId: 'sub-1',
          studentFullName: 'Sara Hassan',
          riskScore: 65,
          suspiciousBehavior: '[{"type":"GAZE_AWAY","count":2}]',
          detectedObjects: '[]',
          reportJson: '{}',
        );
        const cap = ViolationCaptureItem(
          fileName: 'sub-1_GAZE_AWAY_001.jpg',
          violationType: 'GAZE_AWAY',
          fileSizeBytes: 1200,
          downloadUrl: '/api/courses/c1/quizzes/q1/violation-captures/sub-1_GAZE_AWAY_001.jpg',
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
        ).thenAnswer((_) async => const Right([cap]));
        when(
          () => quizzesRepo.getViolationCaptureBytes(
            'c1',
            'q1',
            'sub-1_GAZE_AWAY_001.jpg',
          ),
        ).thenAnswer((_) async => Right(Uint8List.fromList([1, 2, 3, 4])));
      },
      build: buildBloc,
      act: (b) => b.add(const QuizCheatingReportRequested('sub-1')),
      verify: (b) {
        expect(b.state.cheatingReport?.riskScore, 65);
        expect(b.state.violationCaptures.length, 1);
        expect(
          b.state.captureBytesByFileName['sub-1_GAZE_AWAY_001.jpg'],
          Uint8List.fromList([1, 2, 3, 4]),
        );
      },
    );
  });
}
