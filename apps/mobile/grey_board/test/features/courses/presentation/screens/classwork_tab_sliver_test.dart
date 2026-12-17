import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_screen.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_assignments_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/create_quiz_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_my_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_quiz_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_assignments_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_quizzes_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_my_assignment_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_quiz_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/submit_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_quiz_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/classwork_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/classwork_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_quizzes_bloc.dart';
import 'package:grey_board/features/courses/presentation/widgets/classwork_tab_sliver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAssignmentsRepository extends Mock
    implements ICourseAssignmentsRepository {}

class _MockQuizzesRepository extends Mock implements ICourseQuizzesRepository {}

void main() {
  late _MockAssignmentsRepository repository;
  late StreamController<CourseAssignmentsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final dueFuture = DateTime.utc(2027, 1, 20, 23, 59);
  final createdOn = DateTime.utc(2026, 12, 1, 10, 0);

  const instructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.instructor,
  );

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
  );

  const archivedInstructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 12,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
    isArchived: true,
  );

  CourseAssignment makeAssignment({
    String id = 'a1',
    String title = 'Consensus Lab',
    String? instructions = 'Implement leader election.',
    List<AssignmentAttachment>? attachments,
    int attachmentCount = 1,
    int submissionCount = 4,
  }) => CourseAssignment(
    id: id,
    courseId: 'c1',
    title: title,
    instructions: instructions,
    maxPoints: 100,
    dueDate: dueFuture,
    status: AssignmentStatus.launched,
    allowLateSubmission: true,
    latePenaltyPercentagePerDay: 10,
    latePenaltyDurationDays: 2,
    checkPlagiarism: true,
    plagiarismRiskThreshold: 30,
    isAutoGraded: false,
    attachmentCount: attachmentCount,
    submissionCount: submissionCount,
    attachments:
        attachments ??
        [
          AssignmentAttachment(
            id: 'att1',
            fileName: 'spec.pdf',
            fileExtension: 'pdf',
            fileSize: 2048,
            createdOn: createdOn,
          ),
        ],
    createdOn: createdOn,
  );

  setUpAll(() {
    registerFallbackValue(
      CreateAssignmentInput(
        courseId: 'c1',
        title: 'Fallback',
        dueDateUtc: DateTime.utc(2027, 1, 1),
        maxPoints: 10,
      ),
    );
    registerFallbackValue(
      UpdateAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        title: 'Fallback',
        dueDateUtc: DateTime.utc(2027, 1, 1),
        maxPoints: 10,
      ),
    );
    registerFallbackValue(
      const SubmitAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        files: [],
      ),
    );
    registerFallbackValue(
      CreateQuizInput(
        courseId: 'c1',
        title: 'Fallback',
        startDateTimeUtc: DateTime.utc(2027, 1, 1),
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [],
      ),
    );
    registerFallbackValue(
      UpdateQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        title: 'Fallback',
        startDateTimeUtc: DateTime.utc(2027, 1, 1),
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [],
      ),
    );
  });

  setUp(() {
    repository = _MockAssignmentsRepository();
    updatesController =
        StreamController<CourseAssignmentsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.assignmentsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  ClassworkBloc buildBloc() => ClassworkBloc(
    courseId: 'c1',
    repository: repository,
    getAssignmentsUseCase: GetCourseAssignmentsUseCase(repository),
    getAssignmentDetailUseCase: GetAssignmentDetailUseCase(repository),
    createAssignmentUseCase: CreateAssignmentUseCase(repository),
    updateAssignmentUseCase: UpdateAssignmentUseCase(repository),
    deleteAssignmentUseCase: DeleteAssignmentUseCase(repository),
    getMySubmissionUseCase: GetMyAssignmentSubmissionUseCase(repository),
    submitAssignmentUseCase: SubmitAssignmentUseCase(repository),
    deleteMySubmissionUseCase: DeleteMySubmissionUseCase(repository),
  );

  Widget wrapSliver(Widget sliver) => MaterialApp(
    theme: AppTheme.getThemeData(AppThemeMode.light),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(padding: const EdgeInsets.all(16), sliver: sliver),
        ],
      ),
    ),
  );

  testWidgets(
    'Rule 15 toggle switches to Quizzes stub card, Instructor expand opens attachment & confirms delete',
    (tester) async {
      final item = makeAssignment();
      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        CourseAssignmentsCacheSnapshot(assignments: [item], isHydrated: true),
      );
      when(() => repository.deleteAssignment('c1', 'a1'))
          .thenAnswer((_) async => const Right(unit));

      AttachmentViewerArgs? openedArgs;
      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: instructorCourse,
            bloc: bloc,
            onOpenAttachmentOverride: (args) => openedArgs = args,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Rule 15 compact segmented toggle present without redundant Classwork (1) header
      expect(
        find.byKey(const Key('classwork_segment_assignments')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('classwork_segment_quizzes')),
        findsOneWidget,
      );
      expect(find.text('Consensus Lab'), findsOneWidget);

      // Expand assignment card & open prompt attachment
      await tester.tap(find.byKey(const Key('assignment_header_a1')));
      await tester.pumpAndSettle();
      expect(find.text('Implement leader election.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('assignment_attachment_att1')));
      await tester.pump();
      expect(openedArgs?.fileName, 'spec.pdf');

      // Switch to Quizzes segment -> clean placeholder card, then back to Assignments
      await tester.tap(find.byKey(const Key('classwork_segment_quizzes')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('classwork_quizzes_stub_card')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('classwork_segment_assignments')));
      await tester.pumpAndSettle();

      // Instructor popup menu -> Delete confirmation dialog
      await tester.tap(find.byKey(const Key('assignment_menu_a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('assignment_delete_a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      verify(() => repository.deleteAssignment('c1', 'a1')).called(1);
    },
  );

  testWidgets(
    'Student sees submit CTA before submitting and view/delete submission sheet when ungraded; archived hides actions',
    (tester) async {
      final unsubmitted = makeAssignment(
        id: 'a1',
        title: 'Unsubmitted Lab',
        attachments: const [],
        attachmentCount: 0,
      );
      final submitted = makeAssignment(
        id: 'a2',
        title: 'Submitted Lab',
        attachments: const [],
        attachmentCount: 0,
      );
      final mySub = StudentAssignmentSubmission(
        id: 'sub-2',
        assignmentId: 'a2',
        studentUserId: 'stu-1',
        status: AssignmentSubmissionStatus.submitted,
        isLate: false,
        attachments: [
          SubmissionAttachment(
            id: 'sa1',
            fileName: 'my_work.pdf',
            fileExtension: 'pdf',
            fileSize: 4096,
            createdOn: createdOn,
          ),
        ],
        createdOn: createdOn,
      );

      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        CourseAssignmentsCacheSnapshot(
          assignments: [unsubmitted, submitted],
          mySubmissionsByAssignmentId: <String, StudentAssignmentSubmission?>{
            'a1': null,
            'a2': mySub,
          },
          isHydrated: true,
        ),
      );
      when(() => repository.getMySubmission('c1', 'a1'))
          .thenAnswer((_) async => const Right(null));
      when(() => repository.getMySubmission('c1', 'a2'))
          .thenAnswer((_) async => Right(mySub));
      when(() => repository.deleteMySubmission('c1', 'a2'))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSliver(ClassworkTabSliver(course: studentCourse, bloc: bloc)),
      );
      await tester.pumpAndSettle();

      // Expand a1 -> shows Submit button
      await tester.tap(find.byKey(const Key('assignment_header_a1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('assignment_submit_button_a1')),
        findsOneWidget,
      );

      // Expand a2 -> shows View My Submission -> open sheet -> delete submission
      await tester.tap(find.byKey(const Key('assignment_header_a2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('assignment_view_submission_a2')));
      await tester.pumpAndSettle();

      expect(find.text('\u2066my_work.pdf\u2069'), findsOneWidget);
      final deleteConfirmLabel = tester
          .element(find.byType(ClassworkTabSliver))
          .l10n
          .classworkDeleteSubmissionAction;
      await tester.tap(find.byKey(const Key('my_submission_delete_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(deleteConfirmLabel).last);
      await tester.pumpAndSettle();
      verify(() => repository.deleteMySubmission('c1', 'a2')).called(1);

      // Archived instructor course keeps View submissions menu, hides Edit & Delete
      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        CourseAssignmentsCacheSnapshot(
          assignments: [unsubmitted.copyWith(isPublishedLocally: true)],
          isHydrated: true,
        ),
      );
      final archivedBloc = buildBloc();
      addTearDown(archivedBloc.close);

      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: archivedInstructorCourse,
            bloc: archivedBloc,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assignment_published_a1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('assignment_menu_a1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('assignment_view_submissions_a1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('assignment_edit_a1')), findsNothing);
      expect(find.byKey(const Key('assignment_delete_a1')), findsNothing);
    },
  );

  testWidgets(
    'Calm Airplane Mode preserves cached assignment list and shows offline error toast',
    (tester) async {
      final item = makeAssignment(id: 'a1', title: 'Offline Cached Lab');
      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        CourseAssignmentsCacheSnapshot(assignments: [item], isHydrated: true),
      );
      when(() => repository.getAssignments('c1', forceRefresh: true))
          .thenAnswer(
            (_) async => const Left(NetworkFailure('No internet connection')),
          );

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSliver(ClassworkTabSliver(course: instructorCourse, bloc: bloc)),
      );
      await tester.pumpAndSettle();

      bloc.add(const ClassworkLoadRequested(forceRefresh: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Offline Cached Lab'), findsOneWidget);
      expect(find.text('No internet connection'), findsOneWidget);
    },
  );

  testWidgets(
    'Quizzes segment renders QuizCard, explicit video-only camera disclosure, and Instructor Create/Edit/Delete flows',
    (tester) async {
      final quizRepo = _MockQuizzesRepository();
      final quizUpdates =
          StreamController<CourseQuizzesCacheUpdate>.broadcast();
      final quizRemoved = StreamController<String>.broadcast();
      addTearDown(() async {
        await quizUpdates.close();
        await quizRemoved.close();
      });
      when(() => quizRepo.quizzesUpdates).thenAnswer((_) => quizUpdates.stream);
      when(() => quizRepo.courseRemovedEvents)
          .thenAnswer((_) => quizRemoved.stream);

      final quiz = CourseQuiz(
        id: 'q1',
        courseId: 'c1',
        title: 'Proctored Midterm',
        description: 'Covers Raft consensus.',
        startDateTime: dueFuture,
        durationMinutes: 45,
        totalPoints: 20,
        numberOfQuestions: 1,
        quizType: QuizType.mcqOnly,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: true,
        isPublished: true,
        status: QuizStatus.pending,
        displayStatus: QuizDisplayStatus.upcoming,
        submissionStatus: QuizSubmissionStatus.pending,
        createdOn: createdOn,
      );
      final quizDetail = QuizDetail(
        summary: quiz,
        randomizeQuestions: true,
        showCorrectAnswers: false,
        questions: const [
          QuizQuestion(
            id: 'qq1',
            orderIndex: 0,
            questionType: QuizQuestionType.mcq,
            points: 20,
            questionText: 'What does Raft elect?',
            correctOptionIndex: 0,
            options: [
              QuizOption(
                id: 'o1',
                orderIndex: 0,
                optionText: 'Leader',
                isCorrect: true,
              ),
              QuizOption(
                id: 'o2',
                orderIndex: 1,
                optionText: 'Follower',
                isCorrect: false,
              ),
            ],
          ),
        ],
      );

      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        const CourseAssignmentsCacheSnapshot(assignments: [], isHydrated: true),
      );
      when(() => quizRepo.getCachedQuizzesSync('c1')).thenReturn(
        CourseQuizzesCacheSnapshot(quizzes: [quiz], isHydrated: true),
      );
      when(() => quizRepo.getCachedQuizDetailSync('c1', 'q1')).thenReturn(null);
      when(
        () => quizRepo.getQuizDetail(
          'c1',
          'q1',
          forceRefresh: any(named: 'forceRefresh'),
          useRamCache: any(named: 'useRamCache'),
        ),
      ).thenAnswer((_) async => Right(quizDetail));
      when(() => quizRepo.updateQuiz(any()))
          .thenAnswer((_) async => const Right(unit));
      when(() => quizRepo.deleteQuiz('c1', 'q1'))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc()
        ..add(const ClassworkSegmentChanged(ClassworkSegment.quizzes));
      final qBloc = CourseQuizzesBloc(
        courseId: 'c1',
        repository: quizRepo,
        getQuizzesUseCase: GetCourseQuizzesUseCase(quizRepo),
        getQuizDetailUseCase: GetQuizDetailUseCase(quizRepo),
        createQuizUseCase: CreateQuizUseCase(quizRepo),
        updateQuizUseCase: UpdateQuizUseCase(quizRepo),
        deleteQuizUseCase: DeleteQuizUseCase(quizRepo),
      );
      addTearDown(() async {
        await bloc.close();
        await qBloc.close();
      });

      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: instructorCourse,
            bloc: bloc,
            quizzesBloc: qBloc,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('classwork_segment_assignments')),
          matching: find.text('\u20660\u2069'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('classwork_segment_quizzes')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('quiz_card_q1')), findsOneWidget);
      expect(find.byKey(const Key('quiz_published_q1')), findsOneWidget);

      // Expand reveals explicit video-only camera disclosure
      await tester.tap(find.byKey(const Key('quiz_header_q1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_camera_policy_q1')), findsOneWidget);

      // Edit triggers getQuizDetail and opens QuizEditorSheet
      await tester.tap(find.byKey(const Key('quiz_menu_q1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz_menu_edit_q1')));
      await tester.pumpAndSettle();
      verify(
        () => quizRepo.getQuizDetail(
          'c1',
          'q1',
          forceRefresh: any(named: 'forceRefresh'),
          useRamCache: any(named: 'useRamCache'),
        ),
      ).called(1);
      expect(find.byKey(const Key('quiz_title_field')), findsOneWidget);
      final submitButtonBeforeEdit = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitButtonBeforeEdit.onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('quiz_title_field')),
        'Midterm Quiz Updated',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('quiz_editor_submit_button')));
      await tester.pumpAndSettle();
      verify(() => quizRepo.updateQuiz(any())).called(1);

      // Delete opens destructive confirm dialog and deletes
      await tester.tap(find.byKey(const Key('quiz_menu_q1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz_menu_delete_q1')));
      await tester.pumpAndSettle();
      final deleteLabel = tester
          .element(find.byType(ClassworkTabSliver))
          .l10n
          .delete;
      await tester.tap(find.text(deleteLabel).last);
      await tester.pumpAndSettle();
      verify(() => quizRepo.deleteQuiz('c1', 'q1')).called(1);

      // Archived course keeps View submissions in quiz menu while hiding Edit/Delete
      final archivedBloc = buildBloc()
        ..add(const ClassworkSegmentChanged(ClassworkSegment.quizzes));
      addTearDown(archivedBloc.close);
      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: archivedInstructorCourse,
            bloc: archivedBloc,
            quizzesBloc: qBloc,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz_menu_q1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_menu_submissions_q1')), findsOneWidget);
      expect(find.byKey(const Key('quiz_menu_edit_q1')), findsNothing);
      expect(find.byKey(const Key('quiz_menu_delete_q1')), findsNothing);
    },
  );

  testWidgets(
    'Student sees Start Quiz on active quiz and View Answers on ended quiz opening QuizAnswerReviewSheet',
    (tester) async {
      final quizRepo = _MockQuizzesRepository();
      final quizUpdates =
          StreamController<CourseQuizzesCacheUpdate>.broadcast();
      final quizRemoved = StreamController<String>.broadcast();
      addTearDown(() async {
        await quizUpdates.close();
        await quizRemoved.close();
      });
      when(() => quizRepo.quizzesUpdates).thenAnswer((_) => quizUpdates.stream);
      when(() => quizRepo.courseRemovedEvents)
          .thenAnswer((_) => quizRemoved.stream);

      final activeQuiz = CourseQuiz(
        id: 'q-act',
        courseId: 'c1',
        title: 'Live Pop Quiz',
        startDateTime: DateTime.now().toUtc().subtract(
          const Duration(minutes: 5),
        ),
        durationMinutes: 30,
        totalPoints: 10,
        numberOfQuestions: 1,
        quizType: QuizType.mcqOnly,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: false,
        status: QuizStatus.launched,
        displayStatus: QuizDisplayStatus.active,
        submissionStatus: QuizSubmissionStatus.pending,
        createdOn: DateTime.utc(2026, 12, 1),
      );
      final endedQuiz = CourseQuiz(
        id: 'q-end',
        courseId: 'c1',
        title: 'Past Quiz',
        startDateTime: DateTime.utc(2026, 1, 1, 10, 0),
        durationMinutes: 30,
        totalPoints: 10,
        numberOfQuestions: 1,
        quizType: QuizType.mcqOnly,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: false,
        status: QuizStatus.ended,
        displayStatus: QuizDisplayStatus.completed,
        submissionStatus: QuizSubmissionStatus.submitted,
        createdOn: DateTime.utc(2025, 12, 30),
      );
      final reviewDetail = QuizDetail(
        summary: endedQuiz,
        randomizeQuestions: false,
        showCorrectAnswers: true,
        questions: const [
          QuizQuestion(
            id: 'qq1',
            orderIndex: 0,
            questionType: QuizQuestionType.mcq,
            points: 10,
            questionText: 'Leader election?',
            correctOptionIndex: 0,
            options: [
              QuizOption(
                id: 'o1',
                orderIndex: 0,
                optionText: 'Raft',
                isCorrect: true,
              ),
              QuizOption(
                id: 'o2',
                orderIndex: 1,
                optionText: 'None',
                isCorrect: false,
              ),
            ],
          ),
        ],
      );

      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        const CourseAssignmentsCacheSnapshot(assignments: [], isHydrated: true),
      );
      when(() => quizRepo.getCachedQuizzesSync('c1')).thenReturn(
        CourseQuizzesCacheSnapshot(
          quizzes: [activeQuiz, endedQuiz],
          isHydrated: true,
        ),
      );
      when(
        () => quizRepo.getQuizDetail(
          'c1',
          'q-end',
          forceRefresh: true,
          useRamCache: false,
        ),
      ).thenAnswer((_) async => Right(reviewDetail));

      final bloc = buildBloc()
        ..add(const ClassworkSegmentChanged(ClassworkSegment.quizzes));
      final qBloc = CourseQuizzesBloc(
        courseId: 'c1',
        repository: quizRepo,
        getQuizzesUseCase: GetCourseQuizzesUseCase(quizRepo),
        getQuizDetailUseCase: GetQuizDetailUseCase(quizRepo),
        createQuizUseCase: CreateQuizUseCase(quizRepo),
        updateQuizUseCase: UpdateQuizUseCase(quizRepo),
        deleteQuizUseCase: DeleteQuizUseCase(quizRepo),
      );
      addTearDown(() async {
        await bloc.close();
        await qBloc.close();
      });

      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: studentCourse,
            bloc: bloc,
            quizzesBloc: qBloc,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quiz_header_q-act')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_start_q-act')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quiz_header_q-end')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_view_answers_q-end')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quiz_view_answers_q-end')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz_review_question_qq1')), findsOneWidget);
      expect(find.text('Leader election?'), findsOneWidget);
    },
  );

  testWidgets(
    'student attachment preview preserves preventRecording and gates downloadEndpointPath on allowDeviceDownload',
    (tester) async {
      const protectedStudentCourse = CourseDetail(
        courseId: 'c1',
        courseName: 'Distributed Systems',
        generatedCode: 'DIST2026',
        numberOfStudentsEnrolled: 12,
        allowWaitlist: false,
        visibility: CourseVisibility.public,
        userRole: CourseUserRole.student,
        preventRecording: true,
        allowDeviceDownload: false,
      );
      final assignment = makeAssignment(id: 'a1');
      when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
        CourseAssignmentsCacheSnapshot(
          assignments: [assignment],
          isHydrated: true,
        ),
      );
      when(() => repository.getMySubmission('c1', 'a1'))
          .thenAnswer((_) async => const Right(null));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      AttachmentViewerArgs? capturedArgs;
      await tester.pumpWidget(
        wrapSliver(
          ClassworkTabSliver(
            course: protectedStudentCourse,
            bloc: bloc,
            onOpenAttachmentOverride: (args) => capturedArgs = args,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('assignment_header_a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('assignment_attachment_att1')));
      await tester.pumpAndSettle();

      expect(capturedArgs, isNotNull);
      expect(capturedArgs!.attachmentId, 'att1');
      expect(capturedArgs!.preventRecording, isTrue);
      expect(capturedArgs!.allowDeviceDownload, isFalse);
      expect(capturedArgs!.downloadEndpointPath, isNull);
    },
  );
}
