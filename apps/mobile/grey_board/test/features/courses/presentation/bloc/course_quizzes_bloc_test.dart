import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_quiz_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_quiz_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_quizzes_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_quiz_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_quiz_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_quizzes_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_quizzes_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_quizzes_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuizzesRepository extends Mock implements ICourseQuizzesRepository {}

void main() {
  late _MockQuizzesRepository repository;
  late StreamController<CourseQuizzesCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final startFuture = DateTime.utc(2027, 1, 20, 10, 0);
  final createdOn = DateTime.utc(2026, 12, 1, 9, 0);

  CourseQuiz makeQuiz({String id = 'q1', String title = 'Midterm'}) =>
      CourseQuiz(
        id: id,
        courseId: 'c1',
        title: title,
        startDateTime: startFuture,
        durationMinutes: 30,
        totalPoints: 20,
        numberOfQuestions: 2,
        quizType: QuizType.mcqOnly,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: true,
        isPublished: false,
        status: QuizStatus.pending,
        displayStatus: QuizDisplayStatus.upcoming,
        submissionStatus: QuizSubmissionStatus.pending,
        createdOn: createdOn,
      );

  setUpAll(() {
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
    repository = _MockQuizzesRepository();
    updatesController = StreamController<CourseQuizzesCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.quizzesUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  CourseQuizzesBloc buildBloc() => CourseQuizzesBloc(
    courseId: 'c1',
    repository: repository,
    getQuizzesUseCase: GetCourseQuizzesUseCase(repository),
    getQuizDetailUseCase: GetQuizDetailUseCase(repository),
    createQuizUseCase: CreateQuizUseCase(repository),
    updateQuizUseCase: UpdateQuizUseCase(repository),
    deleteQuizUseCase: DeleteQuizUseCase(repository),
  );

  test('0ms sync seed + calm Airplane Mode suppresses passive offline error when cached quizzes exist', () async {
    final cached = makeQuiz(id: 'q-cached', title: 'Cached Quiz');
    when(() => repository.getCachedQuizzesSync('c1')).thenReturn(
      CourseQuizzesCacheSnapshot(quizzes: [cached], isHydrated: true),
    );
    when(() => repository.getQuizzes('c1', forceRefresh: true))
        .thenAnswer((_) async => const Left(NetworkFailure('No internet')));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    expect(bloc.state.status, CourseQuizzesStatus.loaded);
    expect(bloc.state.quizzes, equals([cached]));

    bloc.add(const CourseQuizzesLoadRequested(forceRefresh: true));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.actionError, isNull);
    expect(bloc.state.quizzes, equals([cached]));
  });

  test('PrepareEdit hydrates QuizDetail in RAM, Create/Update emit editorSuccess, and Delete emits deleted mutation', () async {
    final quiz = makeQuiz(id: 'q1');
    final detail = QuizDetail(
      summary: quiz,
      randomizeQuestions: true,
      showCorrectAnswers: false,
      questions: const [],
    );
    when(
      () => repository.getCachedQuizzesSync('c1'),
    ).thenReturn(CourseQuizzesCacheSnapshot(quizzes: [quiz], isHydrated: true));
    when(() => repository.getCachedQuizDetailSync('c1', 'q1')).thenReturn(null);
    when(
      () => repository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: any(named: 'forceRefresh'),
        useRamCache: any(named: 'useRamCache'),
      ),
    ).thenAnswer((_) async => Right(detail));
    when(() => repository.createQuiz(any()))
        .thenAnswer((_) async => const Right(unit));
    when(() => repository.updateQuiz(any()))
        .thenAnswer((_) async => const Right(unit));
    when(() => repository.deleteQuiz('c1', 'q1'))
        .thenAnswer((_) async => const Right(unit));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(const CourseQuizPrepareEditRequested('q1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.readyToEditQuiz, detail);
    expect(bloc.state.busyQuizIds, isEmpty);

    bloc.add(const CourseQuizEditPromptConsumed());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state.readyToEditQuiz, isNull);

    bloc.add(
      CourseQuizCreateRequested(
        CreateQuizInput(
          courseId: 'c1',
          title: 'New',
          startDateTimeUtc: startFuture,
          durationMinutes: 20,
          totalPoints: 10,
          quizType: QuizType.mcqOnly,
          questions: const [],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.editorSuccess, isTrue);
    expect(bloc.state.lastMutation, CourseQuizMutationKind.created);

    bloc.add(const CourseQuizDeleteRequested('q1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.lastMutation, CourseQuizMutationKind.deleted);
    expect(bloc.state.busyQuizIds, isEmpty);
  });

  test('0ms RAM edit cache emits immediately and triggers silent background refresh', () async {
    final quiz = makeQuiz(id: 'q1');
    final cachedDetail = QuizDetail(
      summary: quiz,
      randomizeQuestions: false,
      showCorrectAnswers: false,
      questions: const [],
    );
    final freshDetail = QuizDetail(
      summary: makeQuiz(id: 'q1', title: 'Midterm Fresh'),
      randomizeQuestions: true,
      showCorrectAnswers: false,
      questions: const [],
    );

    when(
      () => repository.getCachedQuizzesSync('c1'),
    ).thenReturn(CourseQuizzesCacheSnapshot(quizzes: [quiz], isHydrated: true));
    when(() => repository.getCachedQuizDetailSync('c1', 'q1'))
        .thenReturn(cachedDetail);
    when(
      () => repository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: true,
      ),
    ).thenAnswer((_) async => Right(freshDetail));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(const CourseQuizPrepareEditRequested('q1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.readyToEditQuiz, cachedDetail);
    expect(bloc.state.busyQuizIds, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.refreshedQuizDetail, freshDetail);
  });

  test('CourseQuizReviewRequested opens answer sheet when enabled and emits notice when disabled', () async {
    final quiz = makeQuiz(id: 'q1');
    final enabledDetail = QuizDetail(
      summary: quiz,
      randomizeQuestions: false,
      showCorrectAnswers: true,
      questions: const [],
    );
    final disabledDetail = QuizDetail(
      summary: quiz,
      randomizeQuestions: false,
      showCorrectAnswers: false,
      questions: const [],
    );

    when(
      () => repository.getCachedQuizzesSync('c1'),
    ).thenReturn(CourseQuizzesCacheSnapshot(quizzes: [quiz], isHydrated: true));
    when(
      () => repository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(enabledDetail));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(const CourseQuizReviewRequested('q1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.reviewQuizDetail, enabledDetail);
    expect(bloc.state.answersNotEnabledNotice, isFalse);

    bloc.add(const CourseQuizReviewConsumed());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state.reviewQuizDetail, isNull);

    when(
      () => repository.getQuizDetail(
        'c1',
        'q1',
        forceRefresh: true,
        useRamCache: false,
      ),
    ).thenAnswer((_) async => Right(disabledDetail));
    bloc.add(const CourseQuizReviewRequested('q1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.reviewQuizDetail, isNull);
    expect(bloc.state.answersNotEnabledNotice, isTrue);
  });
}
