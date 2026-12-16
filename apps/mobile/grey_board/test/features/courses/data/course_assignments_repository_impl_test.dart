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
import 'package:grey_board/features/courses/data/datasources/course_assignments_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/course_assignments_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/assignment_submission_model.dart';
import 'package:grey_board/features/courses/data/models/course_assignment_model.dart';
import 'package:grey_board/features/courses/data/repositories/course_assignments_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/attachment_upload_input.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment_inputs.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockAssignmentsRemoteDataSource extends Mock
    implements ICourseAssignmentsRemoteDataSource {}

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
  late CourseAssignmentsLocalDataSourceImpl localDataSource;
  late _MockAssignmentsRemoteDataSource remoteDataSource;
  late CourseAssignmentsRepositoryImpl repository;

  final baseDue = DateTime.utc(2026, 12, 30, 23, 59);
  final createdOn = DateTime.utc(2026, 12, 1, 9, 0);

  CourseAssignmentModel makeAssignment({
    String id = 'a1',
    String title = 'Lab 1',
    String? instructions,
    List<AssignmentAttachmentModel>? attachments,
    int attachmentCount = 0,
    int submissionCount = 2,
  }) => CourseAssignmentModel(
    id: id,
    courseId: 'c1',
    title: title,
    instructions: instructions,
    maxPoints: 100,
    dueDate: baseDue,
    status: AssignmentStatus.launched,
    allowLateSubmission: true,
    latePenaltyPercentagePerDay: 10,
    latePenaltyDurationDays: 2,
    checkPlagiarism: false,
    isAutoGraded: false,
    attachmentCount: attachmentCount,
    submissionCount: submissionCount,
    attachments: attachments,
    createdOn: createdOn,
  );

  StudentAssignmentSubmissionModel makeSubmission({
    String id = 's1',
    String assignmentId = 'a1',
  }) => StudentAssignmentSubmissionModel(
    id: id,
    assignmentId: assignmentId,
    studentUserId: 'stu-1',
    status: AssignmentSubmissionStatus.submitted,
    isLate: false,
    attachments: [
      SubmissionAttachmentModel(
        id: 'sa1',
        fileName: 'lab1.pdf',
        fileExtension: 'pdf',
        fileSize: 1024,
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
        dueDateUtc: DateTime.utc(2026, 12, 30),
        maxPoints: 10,
      ),
    );
    registerFallbackValue(
      UpdateAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        title: 'Fallback',
        dueDateUtc: DateTime.utc(2026, 12, 30),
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
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_asgn_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_asgn_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_asgn_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.assignmentsBox);
    storage.registerUserBox(StorageKeys.pdfReaderStateBox);
    storage.registerUserBox(StorageKeys.mediaPlayerStateBox);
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
    localDataSource = CourseAssignmentsLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockAssignmentsRemoteDataSource();
    repository = CourseAssignmentsRepositoryImpl(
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

  test('Rule 10 hydration, _inFlightLoads coalescing, 0ms sync seeding, and hydrated detail preservation', () async {
    final completer = Completer<List<CourseAssignmentModel>>();
    when(
      () => remoteDataSource.getAssignments(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) => completer.future);

    final f1 = repository.getAssignments('c1');
    final f2 = repository.getAssignments('c1');
    completer.complete([makeAssignment(id: 'a1', title: 'Lab 1')]);

    final res = await Future.wait([f1, f2]);
    expect(res[0].isRight(), isTrue);
    expect(res[1].isRight(), isTrue);
    verify(
      () => remoteDataSource.getAssignments(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // Hydrate detail for a1
    final att = AssignmentAttachmentModel(
      id: 'att1',
      fileName: 'prompt.pdf',
      fileExtension: 'pdf',
      fileSize: 2048,
      createdOn: createdOn,
    );
    when(
      () => remoteDataSource.getAssignmentDetail(
        'c1',
        'a1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => makeAssignment(
        id: 'a1',
        title: 'Lab 1',
        instructions: 'Read carefully',
        attachments: [att],
        attachmentCount: 1,
      ),
    );
    await repository.getAssignmentDetail('c1', 'a1');
    verify(
      () => remoteDataSource.getAssignmentDetail(
        'c1',
        'a1',
        isArabic: any(named: 'isArabic'),
      ),
    ).called(1);

    // Subsequent non-forced call hits Rule 10 cache (zero GET)
    final cachedRes = await repository.getAssignments('c1');
    expect(cachedRes.isRight(), isTrue);
    verifyNoMoreInteractions(remoteDataSource);

    // Sync 0ms snapshot returns hydrated assignment immediately
    final snap = repository.getCachedAssignmentsSync('c1');
    expect(snap, isNotNull);
    expect(snap!.isHydrated, isTrue);
    expect(snap.assignments.single.instructions, 'Read carefully');
    expect(snap.assignments.single.attachments, hasLength(1));

    // Forced refresh preserves cached detail when assignment signature matches
    when(
      () => remoteDataSource.getAssignments(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer(
      (_) async => [
        makeAssignment(
          id: 'a1',
          title: 'Lab 1',
          attachmentCount: 1,
          submissionCount: 5,
        ),
      ],
    );
    final refreshed = await repository.getAssignments('c1', forceRefresh: true);
    final item = refreshed.getOrElse(() => throw StateError('')).single;
    expect(item.submissionCount, 5);
    expect(item.instructions, 'Read carefully');
    expect(item.attachments, hasLength(1));
  });

  test('CRUD + submission in-place cache patching and calendarInvalidatedEvents emission', () async {
    final invalidatedCal = <String>[];
    final calSub = purger.calendarInvalidatedEvents.listen(invalidatedCal.add);
    addTearDown(calSub.cancel);

    // Create
    final createdModel = makeAssignment(
      id: 'a_new',
      title: 'Created Lab',
      submissionCount: 0,
      attachments: const [],
    );
    when(
      () => remoteDataSource.createAssignment(
        any(),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => createdModel);

    final createRes = await repository.createAssignment(
      CreateAssignmentInput(
        courseId: 'c1',
        title: 'Created Lab',
        dueDateUtc: baseDue,
        maxPoints: 100,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(createRes.isRight(), isTrue);
    expect(localDataSource.getCachedAssignments('c1'), hasLength(1));
    expect(invalidatedCal, ['c1']);

    // Update
    final updatedModel = makeAssignment(
      id: 'a_new',
      title: 'Edited Lab',
      submissionCount: 0,
      attachments: const [],
    );
    when(
      () => remoteDataSource.updateAssignment(
        any(),
        isArabic: any(named: 'isArabic'),
      ),
    ).thenAnswer((_) async => updatedModel);

    final updateRes = await repository.updateAssignment(
      UpdateAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a_new',
        title: 'Edited Lab',
        dueDateUtc: baseDue,
        maxPoints: 100,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(updateRes.isRight(), isTrue);
    expect(
      localDataSource.getCachedAssignments('c1').single.title,
      'Edited Lab',
    );
    expect(invalidatedCal, ['c1', 'c1']);

    // Submit increments submissionCount & caches submission
    final submission = makeSubmission(id: 'sub1', assignmentId: 'a_new');
    when(() => remoteDataSource.submitAssignment(any()))
        .thenAnswer((_) async => submission);

    final subRes = await repository.submitAssignment(
      const SubmitAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a_new',
        files: [],
      ),
    );
    expect(subRes.isRight(), isTrue);
    expect(
      localDataSource.getCachedAssignments('c1').single.submissionCount,
      1,
    );
    expect(localDataSource.getCachedMySubmissions('c1')['a_new']?.id, 'sub1');

    // Delete submission decrements submissionCount & clears my submission
    when(() => remoteDataSource.deleteMySubmission('c1', 'a_new'))
        .thenAnswer((_) async {});
    final delSubRes = await repository.deleteMySubmission('c1', 'a_new');
    expect(delSubRes.isRight(), isTrue);
    expect(
      localDataSource.getCachedAssignments('c1').single.submissionCount,
      0,
    );
    expect(localDataSource.getCachedMySubmissions('c1')['a_new'], isNull);

    // Delete assignment removes item and invalidates calendar again
    when(() => remoteDataSource.deleteAssignment('c1', 'a_new'))
        .thenAnswer((_) async {});
    final delRes = await repository.deleteAssignment('c1', 'a_new');
    await Future<void>.delayed(Duration.zero);
    expect(delRes.isRight(), isTrue);
    expect(localDataSource.getCachedAssignments('c1'), isEmpty);
    expect(invalidatedCal, ['c1', 'c1', 'c1']);
  });

  test('course revocation purges cache vs inline item 422 errors keep assignments intact', () async {
    await localDataSource.replaceAssignments('c1', [makeAssignment()]);

    // Item-level 422 error keeps cache intact
    when(() => remoteDataSource.submitAssignment(any())).thenThrow(
      const ServerException(
        'Already submitted',
        statusCode: 422,
        errorCode:
            CourseAssignmentsRemoteDataSourceImpl.duplicateSubmissionErrorCode,
      ),
    );
    final submitErr = await repository.submitAssignment(
      const SubmitAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        files: [],
      ),
    );
    expect(submitErr.isLeft(), isTrue);
    submitErr.fold((failure) {
      expect(failure, isA<ServerFailure>());
      expect(
        (failure as ServerFailure).errorCode,
        CourseAssignmentsRemoteDataSourceImpl.duplicateSubmissionErrorCode,
      );
    }, (_) => fail('Expected Left'));
    expect(localDataSource.getCachedAssignments('c1'), hasLength(1));

    // Course access revoked triggers purgeCourse and emits courseRemovedEvents
    final removed = <String>[];
    final remSub = repository.courseRemovedEvents.listen(removed.add);
    addTearDown(remSub.cancel);

    when(
      () => remoteDataSource.getAssignments(
        'c1',
        isArabic: any(named: 'isArabic'),
      ),
    ).thenThrow(const CourseAccessRevokedException('Forbidden', 403));

    final revokedRes = await repository.getAssignments(
      'c1',
      forceRefresh: true,
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      revokedRes.fold((f) => f is CourseAccessRevokedFailure, (_) => false),
      isTrue,
    );
    expect(localDataSource.getCachedAssignments('c1'), isEmpty);
    expect(removed, ['c1']);
  });

  test('remote data source sends exact multipart fields (attachments, newAttachments + RemoveAttachmentIds, files) and classifies errors', () async {
    final apiClient = _MockApiClient();
    final mockDio = _MockDio();
    when(() => apiClient.dio).thenReturn(mockDio);
    final remote = CourseAssignmentsRemoteDataSourceImpl(apiClient: apiClient);

    final pdfBytes = Uint8List.fromList(<int>[
      0x25,
      0x50,
      0x44,
      0x46,
      0x2D,
      0x31,
      0x2E,
      0x34,
    ]);
    final sampleUpload = AttachmentUploadInput(
      filePath: '',
      fileName: 'guide.pdf',
      sizeBytes: pdfBytes.length,
      mimeType: 'application/pdf',
      bytes: pdfBytes,
    );

    final assignmentJson = <String, dynamic>{
      'isSuccess': true,
      'data': <String, dynamic>{
        'id': 'a1',
        'courseId': 'c1',
        'title': 'Lab 1',
        'maxPoints': 100,
        'dueDate': '2026-12-30T23:59:00Z',
        'status': 'Launched',
        'allowLateSubmission': false,
        'checkPlagiarism': false,
        'isAutoGraded': false,
        'attachmentCount': 1,
        'submissionCount': 0,
        'createdOn': '2026-12-01T00:00:00Z',
      },
    };

    // Create: uses 'attachments'
    FormData? createForm;
    when(
      () => mockDio.post<dynamic>(
        ApiConstants.courseAssignments('c1'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      createForm = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(
          path: ApiConstants.courseAssignments('c1'),
        ),
        statusCode: 200,
        data: assignmentJson,
      );
    });

    await remote.createAssignment(
      CreateAssignmentInput(
        courseId: 'c1',
        title: 'Lab 1',
        dueDateUtc: baseDue,
        maxPoints: 100,
        attachments: [sampleUpload],
      ),
    );
    expect(createForm, isNotNull);
    expect(createForm!.files.map((e) => e.key), equals(['attachments']));

    // Update: uses 'newAttachments' and repeated 'RemoveAttachmentIds'
    FormData? updateForm;
    when(
      () => mockDio.put<dynamic>(
        ApiConstants.courseAssignmentById('c1', 'a1'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      updateForm = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(
          path: ApiConstants.courseAssignmentById('c1', 'a1'),
        ),
        statusCode: 200,
        data: assignmentJson,
      );
    });

    await remote.updateAssignment(
      UpdateAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        title: 'Lab 1',
        dueDateUtc: baseDue,
        maxPoints: 100,
        removeAttachmentIds: const ['rem-1', 'rem-2'],
        newAttachments: [sampleUpload],
      ),
    );
    expect(updateForm, isNotNull);
    expect(updateForm!.files.map((e) => e.key), equals(['newAttachments']));
    final removedEntries = updateForm!.fields
        .where((e) => e.key == 'RemoveAttachmentIds')
        .map((e) => e.value)
        .toList();
    expect(removedEntries, equals(['rem-1', 'rem-2']));

    // Submit: uses 'files'
    FormData? submitForm;
    when(
      () => mockDio.post<dynamic>(
        ApiConstants.assignmentSubmissions('c1', 'a1'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((inv) async {
      submitForm = inv.namedArguments[#data] as FormData?;
      return Response<dynamic>(
        requestOptions: RequestOptions(
          path: ApiConstants.assignmentSubmissions('c1', 'a1'),
        ),
        statusCode: 200,
        data: <String, dynamic>{
          'isSuccess': true,
          'data': <String, dynamic>{
            'id': 'sub-1',
            'assignmentId': 'a1',
            'studentUserId': 'stu-1',
            'status': 'Submitted',
            'isLate': false,
            'attachments': const [],
            'createdOn': '2026-12-10T00:00:00Z',
          },
        },
      );
    });

    await remote.submitAssignment(
      SubmitAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        files: [sampleUpload],
      ),
    );
    expect(submitForm, isNotNull);
    expect(submitForm!.files.map((e) => e.key), equals(['files']));

    // Error classification: item 404 keeps ServerException inline, while course 403 -> CourseAccessRevokedException
    when(
      () => mockDio.delete<dynamic>(
        ApiConstants.courseAssignmentById('c1', 'missing'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(
          path: ApiConstants.courseAssignmentById('c1', 'missing'),
        ),
        response: Response<dynamic>(
          requestOptions: RequestOptions(
            path: ApiConstants.courseAssignmentById('c1', 'missing'),
          ),
          statusCode: 404,
          data: <String, dynamic>{
            'isSuccess': false,
            'errorCode': 'AssignmentDeleted',
            'message': 'This assignment has been deleted.',
          },
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      remote.deleteAssignment('c1', 'missing'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseAssignmentsRemoteDataSourceImpl.assignmentDeletedErrorCode,
        ),
      ),
    );
  });
}
