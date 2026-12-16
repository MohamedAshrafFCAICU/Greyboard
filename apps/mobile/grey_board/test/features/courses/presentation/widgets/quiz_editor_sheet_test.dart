import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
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
import 'package:grey_board/features/courses/presentation/widgets/quiz_editor_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuizzesRepo extends Mock implements ICourseQuizzesRepository {}

void main() {
  late _MockQuizzesRepo repo;
  late StreamController<CourseQuizzesCacheUpdate> updates;
  late StreamController<String> removed;

  final startFuture = DateTime.utc(2027, 2, 10, 10, 0);
  final createdOn = DateTime.utc(2026, 12, 1, 9, 0);

  setUpAll(() {
    registerFallbackValue(
      CreateQuizInput(
        courseId: 'c1',
        title: 'Fallback',
        startDateTimeUtc: startFuture,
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
        startDateTimeUtc: startFuture,
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [],
      ),
    );
  });

  setUp(() {
    repo = _MockQuizzesRepo();
    updates = StreamController<CourseQuizzesCacheUpdate>.broadcast();
    removed = StreamController<String>.broadcast();
    when(() => repo.quizzesUpdates).thenAnswer((_) => updates.stream);
    when(() => repo.courseRemovedEvents).thenAnswer((_) => removed.stream);
    when(() => repo.getCachedQuizzesSync('c1')).thenReturn(null);
  });

  tearDown(() async {
    await updates.close();
    await removed.close();
  });

  CourseQuizzesBloc buildBloc() => CourseQuizzesBloc(
    courseId: 'c1',
    repository: repo,
    getQuizzesUseCase: GetCourseQuizzesUseCase(repo),
    getQuizDetailUseCase: GetQuizDetailUseCase(repo),
    createQuizUseCase: CreateQuizUseCase(repo),
    updateQuizUseCase: UpdateQuizUseCase(repo),
    deleteQuizUseCase: DeleteQuizUseCase(repo),
  );

  QuizDetail sampleDetail() => QuizDetail(
    summary: CourseQuiz(
      id: 'q1',
      courseId: 'c1',
      title: 'Existing Quiz',
      description: 'Notes',
      startDateTime: startFuture,
      durationMinutes: 30,
      totalPoints: 5,
      numberOfQuestions: 1,
      quizType: QuizType.mcqOnly,
      enableAutoGradingForWrittenQuestions: false,
      enableCheatDetection: false,
      status: QuizStatus.pending,
      createdOn: createdOn,
    ),
    randomizeQuestions: false,
    showCorrectAnswers: false,
    questions: const [
      QuizQuestion(
        id: 'qq1',
        orderIndex: 0,
        questionType: QuizQuestionType.mcq,
        points: 5,
        questionText: 'What is 2+2?',
        correctOptionIndex: 0,
        options: [
          QuizOption(id: 'o1', orderIndex: 0, optionText: '4', isCorrect: true),
          QuizOption(
            id: 'o2',
            orderIndex: 1,
            optionText: '5',
            isCorrect: false,
          ),
        ],
      ),
    ],
  );

  Widget wrapSheet(
    Widget child, {
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) => MaterialApp(
    locale: locale,
    theme: buildLightTheme(languageCode: locale.languageCode),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: child),
      ),
    ),
  );

  testWidgets(
    'Create mode shows "Create Quiz" CTA and Anti-Cheat toggle prompts confirmation dialog',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSheet(QuizEditorSheet(courseId: 'c1', bloc: bloc), textScale: 1.2),
      );
      await tester.pumpAndSettle();

      // Create Quiz button label (never "Create Assignment") and zero overflow at 360dp / 1.2x
      final submitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitBtn.label, 'Create Quiz');
      expect(tester.takeException(), isNull);

      // Anti-cheat toggle ON prompts confirmation: Cancel keeps OFF, Confirm turns ON
      final cheatSwitch = find.byKey(const Key('quiz_cheat_detection_switch'));
      await tester.ensureVisible(cheatSwitch);
      await tester.tap(cheatSwitch);
      await tester.pumpAndSettle();

      final confirmTitle = tester
          .element(find.byType(QuizEditorSheet))
          .l10n
          .classworkQuizCheatConfirmTitle;
      expect(find.text(confirmTitle), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(
            tester.element(find.byType(QuizEditorSheet)).l10n.cancel,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(cheatSwitch).value, isFalse);

      await tester.tap(cheatSwitch);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          tester
              .element(find.byType(QuizEditorSheet))
              .l10n
              .classworkQuizCheatConfirmAction,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(cheatSwitch).value, isTrue);
    },
  );

  testWidgets(
    'Edit mode locks Save Changes until real change is made and renders Points + Attach Image cleanly in AR RTL 1.2x',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => repo.updateQuiz(any()))
          .thenAnswer((_) async => const Right(unit));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSheet(
          QuizEditorSheet(
            courseId: 'c1',
            bloc: bloc,
            initialQuiz: sampleDetail(),
          ),
          locale: const Locale('ar'),
          textScale: 1.2,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Save Changes starts disabled
      var submitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitBtn.onPressed, isNull);

      // Adding trailing spaces alone stays unchanged
      await tester.enterText(
        find.byKey(const Key('quiz_title_field')),
        'Existing Quiz  ',
      );
      await tester.pump();
      submitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitBtn.onPressed, isNull);

      // Real edit enables Save Changes
      await tester.enterText(
        find.byKey(const Key('quiz_title_field')),
        'Updated Quiz',
      );
      await tester.pump();
      submitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitBtn.onPressed, isNotNull);
    },
  );

  testWidgets(
    'Background SWR refresh updates clean Edit form and ignores dirty user edits',
    (tester) async {
      final initial = sampleDetail();
      final fresh = QuizDetail(
        summary: CourseQuiz(
          id: 'q1',
          courseId: 'c1',
          title: 'Server Updated Title',
          startDateTime: initial.summary.startDateTime,
          durationMinutes: 45,
          totalPoints: 10,
          numberOfQuestions: 1,
          quizType: QuizType.mcqOnly,
          enableAutoGradingForWrittenQuestions: false,
          enableCheatDetection: false,
          status: QuizStatus.pending,
          createdOn: initial.summary.createdOn,
        ),
        randomizeQuestions: false,
        showCorrectAnswers: false,
        questions: initial.questions,
      );

      when(() => repo.getCachedQuizDetailSync('c1', 'q1')).thenReturn(initial);
      when(
        () => repo.getQuizDetail(
          'c1',
          'q1',
          forceRefresh: true,
          useRamCache: true,
        ),
      ).thenAnswer((_) async => Right(fresh));

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSheet(
          QuizEditorSheet(courseId: 'c1', bloc: bloc, initialQuiz: initial),
        ),
      );
      await tester.pumpAndSettle();

      // Clean form accepts background SWR update
      bloc.add(const CourseQuizPrepareEditRequested('q1'));
      await tester.pumpAndSettle();
      expect(find.text('Server Updated Title'), findsOneWidget);
      final submitBtnClean = tester.widget<AppActionButton>(
        find.byKey(const Key('quiz_editor_submit_button')),
      );
      expect(submitBtnClean.onPressed, isNull);

      // Dirty form must NOT be clobbered by a later background refresh
      await tester.enterText(
        find.byKey(const Key('quiz_title_field')),
        'Instructor Draft',
      );
      await tester.pump();
      bloc.add(
        CourseQuizBackgroundDetailArrived(
          QuizDetail(
            summary: fresh.summary.copyWith(title: 'Should Be Ignored'),
            randomizeQuestions: false,
            showCorrectAnswers: false,
            questions: initial.questions,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Instructor Draft'), findsOneWidget);
      expect(find.text('Should Be Ignored'), findsNothing);
    },
  );

  testWidgets(
    'Rescheduling an ended quiz into the future via duration unlocks Anti-Cheat toggle',
    (tester) async {
      final endedStart = DateTime.now().toUtc().subtract(
        const Duration(hours: 2),
      );
      final endedDetail = QuizDetail(
        summary: CourseQuiz(
          id: 'q-ended',
          courseId: 'c1',
          title: 'Ended Quiz',
          startDateTime: endedStart,
          durationMinutes: 15,
          totalPoints: 5,
          numberOfQuestions: 1,
          quizType: QuizType.mcqOnly,
          enableAutoGradingForWrittenQuestions: false,
          enableCheatDetection: false,
          status: QuizStatus.ended,
          createdOn: createdOn,
        ),
        randomizeQuestions: false,
        showCorrectAnswers: false,
        questions: sampleDetail().questions,
      );

      final bloc = buildBloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        wrapSheet(
          QuizEditorSheet(courseId: 'c1', bloc: bloc, initialQuiz: endedDetail),
        ),
      );
      await tester.pumpAndSettle();

      // Initially ended -> switch is disabled and ended note is shown
      var cheatSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('quiz_cheat_detection_switch')),
      );
      expect(cheatSwitch.onChanged, isNull);

      // Extending duration into the future unlocks the toggle
      await tester.enterText(
        find.byKey(const Key('quiz_duration_field')),
        '300',
      );
      await tester.pumpAndSettle();

      cheatSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('quiz_cheat_detection_switch')),
      );
      expect(cheatSwitch.onChanged, isNotNull);
    },
  );
}
