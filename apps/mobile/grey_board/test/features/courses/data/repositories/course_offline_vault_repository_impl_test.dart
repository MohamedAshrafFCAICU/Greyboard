import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/media_limits.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/encrypted_course_vault_service.dart';
import 'package:grey_board/core/services/offline_vault_manifest.dart';
import 'package:grey_board/features/courses/data/repositories/course_offline_vault_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_attachment.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_announcement.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:grey_board/features/courses/domain/entities/course_material.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';
import 'package:grey_board/features/courses/domain/entities/material_module.dart';
import 'package:grey_board/features/courses/domain/entities/offline_vault_entities.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_assignments_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_calendar_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_content_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_quizzes_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockVaultService extends Mock implements EncryptedCourseVaultService {}

class _MockAnnouncementRepo extends Mock implements IAnnouncementRepository {}

class _MockContentRepo extends Mock implements ICourseContentRepository {}

class _MockCourseRepo extends Mock implements ICourseRepository {}

class _MockAssignmentsRepo extends Mock
    implements ICourseAssignmentsRepository {}

class _MockQuizzesRepo extends Mock implements ICourseQuizzesRepository {}

class _MockCalendarRepo extends Mock implements ICourseCalendarRepository {}

class _MockLiveSessionsRepo extends Mock
    implements ICourseLiveSessionsRepository {}

void main() {
  late _MockVaultService vaultService;
  late _MockAnnouncementRepo announcementRepo;
  late _MockContentRepo contentRepo;
  late _MockCourseRepo courseRepo;
  late _MockAssignmentsRepo assignmentsRepo;
  late _MockQuizzesRepo quizzesRepo;
  late _MockCalendarRepo calendarRepo;
  late _MockLiveSessionsRepo liveSessionsRepo;
  late StreamController<String> vaultChanges;
  late CourseOfflineVaultRepositoryImpl repo;

  final now = DateTime.utc(2026, 12, 15);

  CourseDetail makeCourse({CourseUserRole role = CourseUserRole.student}) =>
      CourseDetail(
        courseId: 'c1',
        courseName: 'Distributed Systems',
        generatedCode: 'DIST26',
        numberOfStudentsEnrolled: 20,
        allowWaitlist: false,
        visibility: CourseVisibility.private,
        userRole: role,
        allowDeviceDownload: false,
        preventRecording: true,
      );

  CourseAssignment makeAssignment({
    required String id,
    int attachmentCount = 0,
    List<AssignmentAttachment>? attachments,
    String? instructions,
  }) => CourseAssignment(
    id: id,
    courseId: 'c1',
    title: 'Assignment $id',
    instructions: instructions,
    maxPoints: 100,
    dueDate: now.add(const Duration(days: 3)),
    status: AssignmentStatus.launched,
    allowLateSubmission: false,
    checkPlagiarism: false,
    isAutoGraded: false,
    attachmentCount: attachmentCount,
    submissionCount: 1,
    attachments: attachments,
    createdOn: now,
  );

  CourseQuiz makeQuiz(String id) => CourseQuiz(
    id: id,
    courseId: 'c1',
    title: 'Midterm Quiz',
    startDateTime: now.add(const Duration(days: 5)),
    durationMinutes: 30,
    totalPoints: 20,
    numberOfQuestions: 10,
    quizType: QuizType.mcqOnly,
    enableAutoGradingForWrittenQuestions: false,
    enableCheatDetection: true,
    status: QuizStatus.pending,
    createdOn: now,
  );

  setUpAll(() {
    registerFallbackValue(CancelToken());
  });

  setUp(() {
    vaultService = _MockVaultService();
    announcementRepo = _MockAnnouncementRepo();
    contentRepo = _MockContentRepo();
    courseRepo = _MockCourseRepo();
    assignmentsRepo = _MockAssignmentsRepo();
    quizzesRepo = _MockQuizzesRepo();
    calendarRepo = _MockCalendarRepo();
    liveSessionsRepo = _MockLiveSessionsRepo();
    vaultChanges = StreamController<String>.broadcast();
    when(() => vaultService.vaultChangedEvents)
        .thenAnswer((_) => vaultChanges.stream);
    when(() => vaultService.getTotalVaultUsageBytes())
        .thenAnswer((_) async => 0);
    when(
      () => vaultService.markTabsSaved(
        courseId: any(named: 'courseId'),
        tabs: any(named: 'tabs'),
        metadataCounts: any(named: 'metadataCounts'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => vaultService.deleteVaultItems(
        courseId: any(named: 'courseId'),
        itemIds: any(named: 'itemIds'),
      ),
    ).thenAnswer((_) async {});

    when(() => courseRepo.getCachedCourseDetailSync('c1'))
        .thenReturn(makeCourse());
    when(
      () => courseRepo.getCourseDetail(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(makeCourse()));
    when(() => calendarRepo.getCourseEvents('c1', forceRefresh: true))
        .thenAnswer((_) async => const Right(<CourseCalendarEvent>[]));
    when(() => liveSessionsRepo.getLiveSessions('c1', forceRefresh: true))
        .thenAnswer((_) async => const Right(<CourseLiveSession>[]));

    repo = CourseOfflineVaultRepositoryImpl(
      vaultService: vaultService,
      announcementRepository: announcementRepo,
      contentRepository: contentRepo,
      courseRepository: courseRepo,
      assignmentsRepository: assignmentsRepo,
      quizzesRepository: quizzesRepo,
      calendarRepository: calendarRepo,
      liveSessionsRepository: liveSessionsRepo,
    );
  });

  tearDown(() async {
    await vaultChanges.close();
  });

  test('syncCourseTabs hydrates missing announcement detail attachments, skips saved items, and prunes stale server deletions', () async {
    final collapsedAnnouncement = CourseAnnouncement(
      id: 'ann1',
      courseId: 'c1',
      createdByUserId: 'u1',
      createdByName: 'Prof. Ali',
      title: 'Midterm Syllabus',
      content: 'See attached',
      isPinned: false,
      allowComments: true,
      isEdited: false,
      commentCount: 0,
      attachmentCount: 1,
      createdOn: now,
      attachments: null, // forces detail lookup
    );
    final hydratedAnnouncement = collapsedAnnouncement.copyWith(
      attachments: null,
    );
    final fullDetail = CourseAnnouncement(
      id: 'ann1',
      courseId: 'c1',
      createdByUserId: 'u1',
      createdByName: 'Prof. Ali',
      title: 'Midterm Syllabus',
      content: 'See attached',
      isPinned: false,
      allowComments: true,
      isEdited: false,
      commentCount: 0,
      attachmentCount: 1,
      createdOn: now,
      attachments: [
        AnnouncementAttachment(
          id: 'att1',
          fileName: 'syllabus.pdf',
          fileExtension: 'pdf',
          fileSize: 512,
          createdOn: now,
        ),
      ],
    );
    expect(hydratedAnnouncement.needsDetailFetchForAttachments, isTrue);

    final module = MaterialModule(
      moduleId: 'm1',
      courseId: 'c1',
      name: 'Week 1',
      orderIndex: 0,
      createdOn: now,
      materials: [
        CourseMaterial(
          id: 'mat1',
          moduleId: 'm1',
          fileName: 'slides.pdf',
          filePath: 'slides.pdf',
          fileExtension: 'pdf',
          fileSize: 1024,
          orderIndex: 0,
          createdOn: now,
        ),
      ],
    );

    when(() => announcementRepo.getAnnouncements('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([collapsedAnnouncement]));
    when(() => announcementRepo.getAnnouncementDetail('c1', 'ann1'))
        .thenAnswer((_) async => Right(fullDetail));
    when(() => contentRepo.getModulesWithContent('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([module]));

    // Existing manifest has mat1 (unchanged) + mat_stale (deleted on server)
    final existingManifest = OfflineVaultCourseManifest(
      courseId: 'c1',
      updatedAt: now,
      savedTabs: const {'content'},
      itemsById: {
        'mat1': OfflineVaultItemRecord(
          itemId: 'mat1',
          scope: 'content',
          fileName: 'slides.pdf',
          fileExtension: 'pdf',
          originalSizeBytes: 1024,
          encryptedSizeBytes: 1080,
          endpointPath: '/m1',
          savedAt: now,
        ),
        'mat_stale': OfflineVaultItemRecord(
          itemId: 'mat_stale',
          scope: 'content',
          fileName: 'old.pdf',
          fileExtension: 'pdf',
          originalSizeBytes: 100,
          encryptedSizeBytes: 136,
          endpointPath: '/old',
          savedAt: now,
        ),
      },
    );
    when(() => vaultService.getCourseManifestSync('c1'))
        .thenReturn(existingManifest);
    when(() => vaultService.hasItem(courseId: 'c1', itemId: 'mat1'))
        .thenAnswer((_) async => true);

    when(
      () => vaultService.downloadAndEncryptItem(
        courseId: 'c1',
        scope: 'announcements',
        itemId: 'att1',
        endpointPath: any(named: 'endpointPath'),
        fileName: 'syllabus.pdf',
        fileExtension: 'pdf',
        expectedSizeBytes: 512,
        cancelToken: any(named: 'cancelToken'),
        onDownloadProgress: any(named: 'onDownloadProgress'),
      ),
    ).thenAnswer(
      (_) async => OfflineVaultItemRecord(
        itemId: 'att1',
        scope: 'announcements',
        fileName: 'syllabus.pdf',
        fileExtension: 'pdf',
        originalSizeBytes: 512,
        encryptedSizeBytes: 560,
        endpointPath: '/att1',
        savedAt: now,
      ),
    );

    final result = await repo.syncCourseTabs(
      courseId: 'c1',
      tabs: {OfflineVaultTab.announcements, OfflineVaultTab.content},
    );

    expect(result.isRight(), isTrue);
    final sync = result.getOrElse(() => throw StateError('unreachable'));
    expect(sync.downloadedCount, equals(1)); // att1 only
    expect(sync.skippedCount, equals(1)); // mat1 skipped
    expect(sync.prunedCount, equals(1)); // mat_stale deleted
    verify(
      () =>
          vaultService.deleteVaultItems(courseId: 'c1', itemIds: ['mat_stale']),
    ).called(1);
    verifyNever(() => calendarRepo.getCourseEvents(any(), forceRefresh: true));
  });

  test('syncCourseTabs aborts cleanly on quota hard cap without calling downloadAndEncryptItem', () async {
    when(() => contentRepo.getModulesWithContent('c1', forceRefresh: true))
        .thenAnswer(
          (_) async => Right([
            MaterialModule(
              moduleId: 'm1',
              courseId: 'c1',
              name: 'Week 1',
              orderIndex: 0,
              createdOn: now,
              materials: [
                CourseMaterial(
                  id: 'huge',
                  moduleId: 'm1',
                  fileName: 'huge.mp4',
                  filePath: 'huge.mp4',
                  fileExtension: 'mp4',
                  fileSize: 100 * 1024 * 1024,
                  orderIndex: 0,
                  createdOn: now,
                ),
              ],
            ),
          ]),
        );
    when(() => vaultService.getCourseManifestSync('c1')).thenReturn(null);
    when(() => vaultService.getTotalVaultUsageBytes())
        .thenAnswer((_) async => MediaLimits.offlineVaultHardLimitBytes - 1024);

    final result = await repo.syncCourseTabs(
      courseId: 'c1',
      tabs: {OfflineVaultTab.content},
    );
    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<OfflineVaultQuotaFailure>()),
      (_) => fail('Expected quota failure'),
    );
  });

  test('student classwork + all-tabs sync hydrates assignment details & mySubmission, vaults prompt attachments only, syncs safe quiz/calendar/live metadata, and skips Tier-1 endpoints', () async {
    final a1List = makeAssignment(id: 'a1', attachmentCount: 1);
    final a2List = makeAssignment(id: 'a2', attachmentCount: 0);
    final a1Detail = makeAssignment(
      id: 'a1',
      attachmentCount: 1,
      instructions: 'Solve tasks 1..3',
      attachments: [
        AssignmentAttachment(
          id: 'brief_1',
          fileName: 'brief.pdf',
          fileExtension: 'pdf',
          fileSize: 700,
          createdOn: now,
        ),
      ],
    );
    final a2Detail = makeAssignment(
      id: 'a2',
      attachmentCount: 0,
      instructions: 'Text-only prompt',
      attachments: const [],
    );

    final stuSub = StudentAssignmentSubmission(
      id: 'sub1',
      assignmentId: 'a1',
      studentUserId: 'stu1',
      status: AssignmentSubmissionStatus.submitted,
      isLate: false,
      attachments: [
        SubmissionAttachment(
          id: 'sub_file_1',
          fileName: 'my_answer.pdf',
          fileExtension: 'pdf',
          fileSize: 999,
          createdOn: now,
        ),
      ],
      createdOn: now,
    );

    when(() => announcementRepo.getAnnouncements('c1', forceRefresh: true))
        .thenAnswer((_) async => const Right(<CourseAnnouncement>[]));
    when(() => contentRepo.getModulesWithContent('c1', forceRefresh: true))
        .thenAnswer((_) async => const Right(<MaterialModule>[]));
    when(() => assignmentsRepo.getAssignments('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([a1List, a2List]));
    when(() => assignmentsRepo.getAssignmentDetail('c1', 'a1'))
        .thenAnswer((_) async => Right(a1Detail));
    when(() => assignmentsRepo.getAssignmentDetail('c1', 'a2'))
        .thenAnswer((_) async => Right(a2Detail));
    when(() => assignmentsRepo.getMySubmission('c1', 'a1', forceRefresh: true))
        .thenAnswer((_) async => Right(stuSub));
    // Non-fatal 404 when student hasn't submitted a2 yet
    when(() => assignmentsRepo.getMySubmission('c1', 'a2', forceRefresh: true))
        .thenAnswer((_) async => const Left(NotFoundFailure('No submission')));
    when(() => quizzesRepo.getQuizzes('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([makeQuiz('q1')]));

    when(() => vaultService.getCourseManifestSync('c1')).thenReturn(null);
    when(
      () => vaultService.downloadAndEncryptItem(
        courseId: 'c1',
        scope: 'classwork',
        itemId: 'brief_1',
        endpointPath:
            '/api/course/c1/assignments/a1/attachments/brief_1/download',
        fileName: 'brief.pdf',
        fileExtension: 'pdf',
        expectedSizeBytes: 700,
        cancelToken: any(named: 'cancelToken'),
        onDownloadProgress: any(named: 'onDownloadProgress'),
      ),
    ).thenAnswer(
      (_) async => OfflineVaultItemRecord(
        itemId: 'brief_1',
        scope: 'classwork',
        fileName: 'brief.pdf',
        fileExtension: 'pdf',
        originalSizeBytes: 700,
        encryptedSizeBytes: 740,
        endpointPath:
            '/api/course/c1/assignments/a1/attachments/brief_1/download',
        savedAt: now,
      ),
    );

    final result = await repo.syncCourseTabs(
      courseId: 'c1',
      tabs: OfflineVaultTab.values.toSet(),
    );

    expect(result.isRight(), isTrue);
    final sync = result.getOrElse(() => throw StateError('unreachable'));
    expect(sync.downloadedCount, equals(1));

    // Never vaults student submission binary files
    verifyNever(
      () => vaultService.downloadAndEncryptItem(
        courseId: any(named: 'courseId'),
        scope: any(named: 'scope'),
        itemId: 'sub_file_1',
        endpointPath: any(named: 'endpointPath'),
        fileName: any(named: 'fileName'),
        fileExtension: any(named: 'fileExtension'),
        expectedSizeBytes: any(named: 'expectedSizeBytes'),
        cancelToken: any(named: 'cancelToken'),
        onDownloadProgress: any(named: 'onDownloadProgress'),
      ),
    );
    // Strict Tier-1 exclusions
    verifyNever(
      () => quizzesRepo.getQuizDetail(
        any(),
        any(),
        forceRefresh: any(named: 'forceRefresh'),
        useRamCache: any(named: 'useRamCache'),
      ),
    );
    verifyNever(() => liveSessionsRepo.joinLiveSession(any(), any()));
    verifyNever(
      () => liveSessionsRepo.getViolations(
        any(),
        any(),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    );
    verify(
      () => vaultService.markTabsSaved(
        courseId: 'c1',
        tabs: {'announcements', 'classwork', 'content'},
        metadataCounts: {'announcements': 0, 'classwork': 3, 'content': 0},
      ),
    ).called(1);
    verify(() => calendarRepo.getCourseEvents('c1', forceRefresh: true))
        .called(1);
    verify(() => liveSessionsRepo.getLiveSessions('c1', forceRefresh: true))
        .called(1);
  });

  test('instructor classwork sync skips getMySubmission and aborts immediately on CourseAccessRevokedFailure', () async {
    when(() => courseRepo.getCachedCourseDetailSync('c1'))
        .thenReturn(makeCourse(role: CourseUserRole.instructor));
    when(() => assignmentsRepo.getAssignments('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([makeAssignment(id: 'a1')]));
    when(() => assignmentsRepo.getAssignmentDetail('c1', 'a1')).thenAnswer(
      (_) async => Right(makeAssignment(id: 'a1', attachments: const [])),
    );
    when(() => quizzesRepo.getQuizzes('c1', forceRefresh: true))
        .thenAnswer((_) async => Right([makeQuiz('q1')]));
    when(() => vaultService.getCourseManifestSync('c1')).thenReturn(null);

    final okRes = await repo.syncCourseTabs(
      courseId: 'c1',
      tabs: {OfflineVaultTab.classwork},
    );
    expect(okRes.isRight(), isTrue);
    verifyNever(
      () => assignmentsRepo.getMySubmission(
        any(),
        any(),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    );

    // Revocation during detail hydration aborts cleanly
    when(() => assignmentsRepo.getAssignmentDetail('c1', 'a1')).thenAnswer(
      (_) async => const Left(CourseAccessRevokedFailure('Revoked')),
    );
    final revokedRes = await repo.syncCourseTabs(
      courseId: 'c1',
      tabs: {OfflineVaultTab.classwork},
    );
    expect(revokedRes.isLeft(), isTrue);
    revokedRes.fold(
      (f) => expect(f, isA<CourseAccessRevokedFailure>()),
      (_) => fail('Expected CourseAccessRevokedFailure'),
    );
  });
}
