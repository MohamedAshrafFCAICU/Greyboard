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
import 'package:grey_board/features/courses/domain/entities/course_announcement.dart';
import 'package:grey_board/features/courses/domain/entities/course_material.dart';
import 'package:grey_board/features/courses/domain/entities/material_module.dart';
import 'package:grey_board/features/courses/domain/entities/offline_vault_entities.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_content_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockVaultService extends Mock implements EncryptedCourseVaultService {}

class _MockAnnouncementRepo extends Mock implements IAnnouncementRepository {}

class _MockContentRepo extends Mock implements ICourseContentRepository {}

void main() {
  late _MockVaultService vaultService;
  late _MockAnnouncementRepo announcementRepo;
  late _MockContentRepo contentRepo;
  late StreamController<String> vaultChanges;
  late CourseOfflineVaultRepositoryImpl repo;

  final now = DateTime.utc(2026, 12, 15);

  setUpAll(() {
    registerFallbackValue(CancelToken());
  });

  setUp(() {
    vaultService = _MockVaultService();
    announcementRepo = _MockAnnouncementRepo();
    contentRepo = _MockContentRepo();
    vaultChanges = StreamController<String>.broadcast();
    when(() => vaultService.vaultChangedEvents)
        .thenAnswer((_) => vaultChanges.stream);
    when(() => vaultService.getTotalVaultUsageBytes())
        .thenAnswer((_) async => 0);
    when(
      () => vaultService.markTabsSaved(
        courseId: any(named: 'courseId'),
        tabs: any(named: 'tabs'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => vaultService.deleteVaultItems(
        courseId: any(named: 'courseId'),
        itemIds: any(named: 'itemIds'),
      ),
    ).thenAnswer((_) async {});

    repo = CourseOfflineVaultRepositoryImpl(
      vaultService: vaultService,
      announcementRepository: announcementRepo,
      contentRepository: contentRepo,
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
}
