import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_quizzes_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_quizzes_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/course_quiz_model.dart';
import 'package:grey_board/features/courses/data/models/quiz_submission_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_quizzes_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/attachment_upload_input.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/quiz_grading_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/quiz_submission.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockQuizzesRemoteDataSource extends Mock
    implements ICourseQuizzesRemoteDataSource {}

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late CourseQuizzesLocalDataSourceImpl localDataSource;
  late _MockQuizzesRemoteDataSource remoteDataSource;
  late CourseQuizzesRepositoryImpl repository;

  final startAt = DateTime.utc(2027, 1, 10, 10, 0);
  final createdOn = DateTime.utc(2026, 12, 5, 9, 0);

  setUpAll(() {
    registerFallbackValue(
      CreateQuizInput(
        courseId: 'c1',
        title: 'Fallback',
        startDateTimeUtc: startAt,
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
        startDateTimeUtc: startAt,
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [],
      ),
    );
    registerFallbackValue(
      const SubmitQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        answers: [QuizAnswerInput(questionId: 'q-1', chosenOptionIndex: 0)],
      ),
    );
    registerFallbackValue(
      const GradeQuizQuestionAnswerInput(
        courseId: 'c1',
        quizId: 'q1',
        submissionId: 'sub-1',
        answerId: 'ans-1',
        score: 5,
      ),
    );
    registerFallbackValue(
      const GradeQuizSubmissionInput(
        courseId: 'c1',
        quizId: 'q1',
        submissionId: 'sub-1',
        score: 8,
      ),
    );
  });

  CourseQuizModel makeQuiz({
    String id = 'q1',
    String title = 'Midterm',
    bool isPublished = false,
    bool enableCheatDetection = true,
  }) => CourseQuizModel(
    id: id,
    courseId: 'c1',
    title: title,
    description: 'Quiz description',
    startDateTime: startAt,
    durationMinutes: 30,
    totalPoints: 10,
    numberOfQuestions: 2,
    quizType: QuizType.mcqOnly,
    enableAutoGradingForWrittenQuestions: false,
    enableCheatDetection: enableCheatDetection,
    isPublished: isPublished,
    status: QuizStatus.pending,
    displayStatus: QuizDisplayStatus.upcoming,
    submissionStatus: QuizSubmissionStatus.pending,
    createdOn: createdOn,
  );

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_quiz_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_quiz_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_quiz_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.quizzesBox);
    await storage.initEncryption(
      _InMemorySecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_1');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
    localDataSource = CourseQuizzesLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockQuizzesRemoteDataSource();
    repository = CourseQuizzesRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  test('0ms sync seed reads quizzes_box without storing questions/answers, plus Rule 10 + _inFlightLoads coalescing', () async {
    final completer = Completer<List<CourseQuizModel>>();
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) => completer.future);

    final f1 = repository.getQuizzes('c1');
    final f2 = repository.getQuizzes('c1');
    verify(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).called(1);

    completer.complete([makeQuiz()]);
    final r1 = await f1;
    final r2 = await f2;
    expect(r1.isRight(), isTrue);
    expect(r2.isRight(), isTrue);

    // Raw Hive string never stores questions, options, or correct answers.
    final rawHiveJson = storage.getUserBox(StorageKeys.quizzesBox)!.get('c1')!;
    expect(rawHiveJson.contains('questions'), isFalse);
    expect(rawHiveJson.contains('options'), isFalse);
    expect(rawHiveJson.contains('correctAnswer'), isFalse);

    // 0ms sync read + Rule 10 hydrated skip
    final snapshot = repository.getCachedQuizzesSync('c1');
    expect(snapshot, isNotNull);
    expect(snapshot!.quizzes.single.id, 'q1');

    final r3 = await repository.getQuizzes('c1');
    expect(r3.isRight(), isTrue);
    verifyNever(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    );
  });

  test('createQuiz, updateQuiz, and deleteQuiz patch quizzes_box in place and fire calendarInvalidatedEvents', () async {
    final updates = <CourseQuizzesCacheUpdate>[];
    final calInvalidated = <String>[];
    final sub1 = repository.quizzesUpdates.listen(updates.add);
    final sub2 = purger.calendarInvalidatedEvents.listen(calInvalidated.add);
    addTearDown(() async {
      await sub1.cancel();
      await sub2.cancel();
    });

    final createdModel = makeQuiz(id: 'q-new', title: 'Created Quiz');
    final updatedModel = makeQuiz(
      id: 'q-new',
      title: 'Updated Quiz',
      isPublished: true,
    );

    when(() => remoteDataSource.createQuiz(any())).thenAnswer((_) async {});
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) async => [createdModel]);

    final createRes = await repository.createQuiz(
      CreateQuizInput(
        courseId: 'c1',
        title: 'Created Quiz',
        startDateTimeUtc: startAt,
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [
          QuizQuestionInput(
            orderIndex: 0,
            questionType: QuizQuestionType.mcq,
            points: 10,
            questionText: 'Q1',
            correctOptionIndex: 0,
            options: [
              QuizOptionInput(orderIndex: 0, optionText: 'A', isCorrect: true),
              QuizOptionInput(orderIndex: 1, optionText: 'B', isCorrect: false),
            ],
          ),
        ],
      ),
    );
    expect(createRes.isRight(), isTrue);

    when(() => remoteDataSource.updateQuiz(any())).thenAnswer((_) async {});
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) async => [updatedModel]);

    final updateRes = await repository.updateQuiz(
      UpdateQuizInput(
        courseId: 'c1',
        quizId: 'q-new',
        title: 'Updated Quiz',
        startDateTimeUtc: startAt,
        durationMinutes: 30,
        totalPoints: 10,
        quizType: QuizType.mcqOnly,
        questions: const [],
      ),
    );
    expect(updateRes.isRight(), isTrue);

    when(() => remoteDataSource.deleteQuiz('c1', 'q-new'))
        .thenAnswer((_) async {});
    final deleteRes = await repository.deleteQuiz('c1', 'q-new');
    expect(deleteRes.isRight(), isTrue);

    await Future<void>.delayed(Duration.zero);
    expect(updates.length, greaterThanOrEqualTo(3));
    expect(updates.last.quizzes, isEmpty);
    expect(calInvalidated, equals(['c1', 'c1', 'c1']));
  });

  test('CourseQuizzesRemoteDataSourceImpl sends multipart "{orderIndex}" question images and preserves AttachmentPath on PUT', () async {
    final mockApi = _MockApiClient();
    final mockDio = _MockDio();
    when(() => mockApi.dio).thenReturn(mockDio);
    final ds = CourseQuizzesRemoteDataSourceImpl(apiClient: mockApi);

    FormData? capturedPost;
    when(
      () => mockDio.post<dynamic>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      capturedPost = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(path: ApiConstants.courseQuizzes('c1')),
        statusCode: 201,
        data: <String, dynamic>{'isSuccess': true, 'data': <String, dynamic>{}},
      );
    });

    // Valid PNG header bytes written to a real staged temp file
    final pngBytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
    ]);
    final pngFile = File('${tempDir.path}${Platform.pathSeparator}diagram.png')
      ..writeAsBytesSync(pngBytes);

    await ds.createQuiz(
      CreateQuizInput(
        courseId: 'c1',
        title: 'Image Quiz',
        startDateTimeUtc: startAt,
        durationMinutes: 15,
        totalPoints: 5,
        quizType: QuizType.writtenOnly,
        questions: [
          QuizQuestionInput(
            orderIndex: 0,
            questionType: QuizQuestionType.written,
            points: 5,
            questionText: 'Describe image',
            imageFile: AttachmentUploadInput(
              filePath: pngFile.path,
              fileName: 'diagram.png',
              sizeBytes: pngBytes.length,
              mimeType: 'image/png',
            ),
          ),
        ],
      ),
    );

    expect(capturedPost, isNotNull);
    expect(capturedPost!.files.single.key, '0');

    FormData? capturedPut;
    when(
      () => mockDio.put<dynamic>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      capturedPut = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(path: ApiConstants.courseQuizzes('c1')),
        statusCode: 200,
        data: <String, dynamic>{'isSuccess': true, 'data': <String, dynamic>{}},
      );
    });

    await ds.updateQuiz(
      UpdateQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        title: 'Edited Quiz',
        startDateTimeUtc: startAt,
        durationMinutes: 15,
        totalPoints: 5,
        quizType: QuizType.writtenOnly,
        questions: const [
          QuizQuestionInput(
            orderIndex: 0,
            questionType: QuizQuestionType.written,
            points: 5,
            questionText: 'Describe image',
            attachmentPath: '/uploads/existing.png',
          ),
        ],
      ),
    );

    expect(capturedPut, isNotNull);
    expect(
      capturedPut!.fields.any(
        (e) =>
            e.key == 'Questions[0].AttachmentPath' &&
            e.value == '/uploads/existing.png',
      ),
      isTrue,
    );
    expect(
      capturedPut!.fields.any((e) => e.key == 'QuizId' && e.value == 'q1'),
      isTrue,
    );
  });

  test('maps CourseAccessRevokedException vs inline CheatDetectionChangeNotAllowed cleanly', () async {
    when(() => remoteDataSource.updateQuiz(any())).thenThrow(
      const ServerException(
        'Cheat detection cannot be changed',
        statusCode: 422,
        errorCode: CourseQuizzesRemoteDataSourceImpl
            .cheatDetectionChangeNotAllowedErrorCode,
      ),
    );

    final inlineRes = await repository.updateQuiz(
      UpdateQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        title: 'Quiz',
        startDateTimeUtc: startAt,
        durationMinutes: 15,
        totalPoints: 5,
        quizType: QuizType.writtenOnly,
        questions: const [],
      ),
    );
    inlineRes.fold((f) {
      expect(f, isA<ServerFailure>());
      expect(
        (f as ServerFailure).errorCode,
        CourseQuizzesRemoteDataSourceImpl
            .cheatDetectionChangeNotAllowedErrorCode,
      );
    }, (_) => fail('Expected failure'));

    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenThrow(const CourseAccessRevokedException('Course deleted', 404));
    final revokedRes = await repository.getQuizzes('c1', forceRefresh: true);
    expect(
      revokedRes.fold((f) => f, (_) => null),
      isA<CourseAccessRevokedFailure>(),
    );
  });

  test('_quizDetailRamCache caches strictly in RAM for instructor edit (useRamCache: true), skips student, and clears on delete/forceRefresh/reset', () async {
    final detailModel = QuizDetailModel(
      summary: makeQuiz(id: 'q1'),
      randomizeQuestions: false,
      showCorrectAnswers: true,
      questions: const [
        QuizQuestionModel(
          id: 'qq1',
          orderIndex: 0,
          questionType: QuizQuestionType.mcq,
          points: 10,
          questionText: 'What is 2+2?',
          correctOptionIndex: 0,
          options: [
            QuizOptionModel(
              id: 'o1',
              orderIndex: 0,
              optionText: '4',
              isCorrect: true,
            ),
            QuizOptionModel(
              id: 'o2',
              orderIndex: 1,
              optionText: '5',
              isCorrect: false,
            ),
          ],
        ),
      ],
    );

    when(
      () => remoteDataSource.getQuizDetail(
        'c1',
        'q1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => detailModel);

    // Student read (useRamCache: false) never populates RAM cache.
    final studentRes = await repository.getQuizDetail(
      'c1',
      'q1',
      useRamCache: false,
    );
    expect(studentRes.isRight(), isTrue);
    expect(repository.getCachedQuizDetailSync('c1', 'q1'), isNull);

    // Instructor edit read (useRamCache: true) caches in RAM and returns at 0ms.
    final editRes1 = await repository.getQuizDetail(
      'c1',
      'q1',
      useRamCache: true,
    );
    expect(editRes1.isRight(), isTrue);
    expect(repository.getCachedQuizDetailSync('c1', 'q1'), isNotNull);

    final editRes2 = await repository.getQuizDetail(
      'c1',
      'q1',
      useRamCache: true,
    );
    expect(editRes2.isRight(), isTrue);
    verify(
      () => remoteDataSource.getQuizDetail(
        'c1',
        'q1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(2);

    // forceRefresh getQuizzes clears _quizDetailRamCache for courseId.
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) async => [makeQuiz(id: 'q1')]);
    await repository.getQuizzes('c1', forceRefresh: true);
    expect(repository.getCachedQuizDetailSync('c1', 'q1'), isNull);

    // Repopulate then resetHydration clears cleanly.
    await repository.getQuizDetail('c1', 'q1', useRamCache: true);
    expect(repository.getCachedQuizDetailSync('c1', 'q1'), isNotNull);
    repository.resetHydration();
    expect(repository.getCachedQuizDetailSync('c1', 'q1'), isNull);
  });

  test('submitQuiz builds exact FormData, attaches video, updates quizzes_box, and self-heals AlreadySubmitted', () async {
    final mockApi = _MockApiClient();
    final mockDio = _MockDio();
    when(() => mockApi.dio).thenReturn(mockDio);
    final ds = CourseQuizzesRemoteDataSourceImpl(apiClient: mockApi);

    final videoFile = File('${tempDir.path}${Platform.pathSeparator}rec.mp4')
      ..writeAsBytesSync(Uint8List.fromList([0, 0, 0, 24, 102, 116, 121, 112]));

    FormData? capturedSubmit;
    when(
      () => mockDio.post<dynamic>(
        ApiConstants.submitQuiz('c1', 'q1'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      capturedSubmit = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(
          path: ApiConstants.submitQuiz('c1', 'q1'),
        ),
        statusCode: 200,
        data: {'success': true, 'data': {}},
      );
    });

    await ds.submitQuiz(
      SubmitQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        answers: const [
          QuizAnswerInput(questionId: 'qq1', chosenOptionIndex: 1),
          QuizAnswerInput(questionId: 'qq-empty', textAnswer: '   '),
          QuizAnswerInput(questionId: 'qq2', textAnswer: 'Answer text'),
        ],
        videoFilePath: videoFile.path,
      ),
    );

    expect(capturedSubmit, isNotNull);
    expect(
      capturedSubmit!.fields.any(
        (e) => e.key == 'request.Answers[0].QuizQuestionId' && e.value == 'qq1',
      ),
      isTrue,
    );
    expect(
      capturedSubmit!.fields.any(
        (e) => e.key == 'request.Answers[1].QuizQuestionId' && e.value == 'qq2',
      ),
      isTrue,
    );
    expect(capturedSubmit!.files.single.key, 'video');

    // Repository patches quizzes_box & emits update on submit & AlreadySubmitted
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) async => [makeQuiz(id: 'q1')]);
    await repository.getQuizzes('c1');

    when(() => remoteDataSource.submitQuiz(any())).thenThrow(
      const ServerException(
        'Already submitted',
        statusCode: 422,
        errorCode: CourseQuizzesRemoteDataSourceImpl.alreadySubmittedErrorCode,
      ),
    );
    final res = await repository.submitQuiz(
      const SubmitQuizInput(
        courseId: 'c1',
        quizId: 'q1',
        answers: [QuizAnswerInput(questionId: 'qq1', chosenOptionIndex: 0)],
      ),
    );
    expect(res.isLeft(), isTrue);
    final cached = repository.getCachedQuizzesSync('c1')!.quizzes.single;
    expect(cached.isSubmittedByStudent, isTrue);

    // 403 "not available yet" maps inline QUIZ_NOT_AVAILABLE without purging course
    when(
      () => remoteDataSource.getQuizDetail(
        'c1',
        'q1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenThrow(
      const ServerException(
        'This quiz is not available yet.',
        statusCode: 403,
        errorCode: CourseQuizzesRemoteDataSourceImpl.quizNotAvailableErrorCode,
      ),
    );
    final unavailable = await repository.getQuizDetail('c1', 'q1');
    unavailable.fold((f) {
      expect(f, isA<ServerFailure>());
      expect(f, isNot(isA<CourseAccessRevokedFailure>()));
      expect(
        (f as ServerFailure).errorCode,
        CourseQuizzesRemoteDataSourceImpl.quizNotAvailableErrorCode,
      );
    }, (_) => fail('Expected ServerFailure'));
    expect(repository.getCachedQuizzesSync('c1')!.quizzes, isNotEmpty);
  });

  test('Part B3: RAM SWR caches, in-place grading patches, Tier-1 404 report isolation, publish sync & wipe', () async {
    when(
      () => remoteDataSource.getQuizzes('c1', isArabic: any(named: 'isArabic')),
    ).thenAnswer((_) async => [makeQuiz(id: 'q1')]);
    await repository.getQuizzes('c1');

    final subItem = QuizSubmissionListItemModel(
      submissionId: 'sub-1',
      studentFullName: 'Sara Hassan',
      studentIdInCourse: 'S1',
      submissionDateTime: DateTime.utc(2026, 12, 10, 12),
      gradingStatus: GradingStatus.pending,
    );
    when(() => remoteDataSource.getQuizSubmissions('c1', 'q1'))
        .thenAnswer((_) async => [subItem]);

    final subsRes = await repository.getQuizSubmissions('c1', 'q1');
    expect(subsRes.isRight(), isTrue);
    expect(repository.getCachedQuizSubmissionsSync('c1', 'q1')?.length, 1);

    final detailModel = QuizSubmissionDetailModel(
      submissionId: 'sub-1',
      studentFullName: 'Sara Hassan',
      studentIdInCourse: 'S1',
      submissionDateTime: DateTime.utc(2026, 12, 10, 12),
      totalScore: 0,
      quizTotalPoints: 10,
      gradingStatus: GradingStatus.pending,
      questions: const [
        QuizSubmissionQuestion(
          questionId: 'qq1',
          orderIndex: 0,
          questionType: QuizQuestionType.written,
          points: 10,
          questionText: 'Explain',
          studentAnswer: QuizSubmissionAnswer(
            answerId: 'ans-1',
            textAnswer: 'Answer',
          ),
        ),
      ],
    );
    when(() => remoteDataSource.getQuizSubmissionDetail('c1', 'q1', 'sub-1'))
        .thenAnswer((_) async => detailModel);

    final d1 = await repository.getQuizSubmissionDetail('c1', 'q1', 'sub-1');
    expect(d1.isRight(), isTrue);
    // Second call hits RAM cache with 0 extra network GETs
    await repository.getQuizSubmissionDetail('c1', 'q1', 'sub-1');
    verify(() => remoteDataSource.getQuizSubmissionDetail('c1', 'q1', 'sub-1'))
        .called(1);

    // Grade written answer -> patches detail & promotes list item to Graded in RAM
    when(() => remoteDataSource.gradeQuestionAnswer(any()))
        .thenAnswer((_) async {});
    await repository.gradeQuestionAnswer(
      const GradeQuizQuestionAnswerInput(
        courseId: 'c1',
        quizId: 'q1',
        submissionId: 'sub-1',
        answerId: 'ans-1',
        score: 8,
      ),
    );
    final patchedDetail = repository.getCachedQuizSubmissionDetailSync(
      'c1',
      'q1',
      'sub-1',
    )!;
    expect(patchedDetail.totalScore, 8);
    expect(patchedDetail.isGraded, isTrue);
    expect(
      repository.getCachedQuizSubmissionsSync('c1', 'q1')!.single.isGraded,
      isTrue,
    );

    // 404 cheating report is NEVER cached; 200 OK IS cached in RAM only
    when(
      () => remoteDataSource.getCheatingDetectionReport('c1', 'q1', 'sub-1'),
    ).thenThrow(
      const ServerException(
        'CheatingDetectionReport not found',
        statusCode: 404,
        errorCode:
            CourseQuizzesRemoteDataSourceImpl.cheatingReportNotReadyErrorCode,
      ),
    );
    final notReady = await repository.getCheatingDetectionReport(
      'c1',
      'q1',
      'sub-1',
    );
    expect(notReady.isLeft(), isTrue);
    expect(repository.getCachedCheatingReportSync('c1', 'q1', 'sub-1'), isNull);

    const reportModel = CheatingDetectionReportModel(
      submissionId: 'sub-1',
      studentFullName: 'Sara Hassan',
      riskScore: 45,
      suspiciousBehavior: '[]',
      detectedObjects: '[]',
      reportJson: '{}',
    );
    when(() => remoteDataSource.getCheatingDetectionReport('c1', 'q1', 'sub-1'))
        .thenAnswer((_) async => reportModel);
    await repository.getCheatingDetectionReport('c1', 'q1', 'sub-1');
    await repository.getCheatingDetectionReport('c1', 'q1', 'sub-1');
    verify(
      () => remoteDataSource.getCheatingDetectionReport('c1', 'q1', 'sub-1'),
    ).called(2);
    expect(
      repository.getCachedCheatingReportSync('c1', 'q1', 'sub-1')?.riskScore,
      45,
    );

    // Violation capture bytes are cached strictly in RAM and cleared on close
    final imgBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
    when(
      () => remoteDataSource.getViolationCaptureBytes('c1', 'q1', 'cap1.jpg'),
    ).thenAnswer((_) async => imgBytes);
    final b1 = await repository.getViolationCaptureBytes(
      'c1',
      'q1',
      'cap1.jpg',
    );
    final b2 = await repository.getViolationCaptureBytes(
      'c1',
      'q1',
      'cap1.jpg',
    );
    expect(b1.isRight() && b2.isRight(), isTrue);
    verify(
      () => remoteDataSource.getViolationCaptureBytes('c1', 'q1', 'cap1.jpg'),
    ).called(1);

    repository.clearProctoringSessionCaches('c1', 'q1');
    expect(repository.getCachedCheatingReportSync('c1', 'q1', 'sub-1'), isNull);

    // Publish 422 AlreadyPublished self-heals quizzes_box isPublished=true
    when(() => remoteDataSource.publishQuizGrades('c1', 'q1')).thenThrow(
      const ServerException(
        'Already published',
        statusCode: 422,
        errorCode: CourseQuizzesRemoteDataSourceImpl.alreadyPublishedErrorCode,
      ),
    );
    final pubRes = await repository.publishQuizGrades('c1', 'q1');
    expect(pubRes.isLeft(), isTrue);
    expect(
      repository.getCachedQuizzesSync('c1')!.quizzes.single.isPublished,
      isTrue,
    );

    repository.resetHydration();
    expect(repository.getCachedQuizSubmissionsSync('c1', 'q1'), isNull);
  });
}
