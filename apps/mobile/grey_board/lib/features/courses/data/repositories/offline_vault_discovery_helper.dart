import 'package:dartz/dartz.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/material_module.dart';
import '../../domain/entities/offline_vault_entities.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../../domain/repositories/i_course_content_repository.dart';

/// Descriptor of one remote file eligible for `.gbenc` offline vault sync.
class VaultTargetItem {
  final String itemId;
  final String scope;
  final String endpointPath;
  final String fileName;
  final String fileExtension;
  final int fileSizeBytes;

  const VaultTargetItem({
    required this.itemId,
    required this.scope,
    required this.endpointPath,
    required this.fileName,
    required this.fileExtension,
    required this.fileSizeBytes,
  });
}

/// Discovers and hydrates remote item manifests for offline course sync
/// (including `getAnnouncementDetail` calls for `attachmentCount > 0 && attachments == null`).
class OfflineVaultDiscoveryHelper {
  const OfflineVaultDiscoveryHelper._();

  static Future<Either<Failure, List<VaultTargetItem>>>
  discoverAnnouncementItems({
    required String courseId,
    required IAnnouncementRepository announcementRepository,
    OfflineSyncCancelSignal? cancelSignal,
    void Function(int count)? onMetadataCount,
  }) async {
    final listResult = await announcementRepository.getAnnouncements(
      courseId,
      forceRefresh: true,
    );
    List<CourseAnnouncement>? announcements;
    Failure? listFailure;
    listResult.fold((f) => listFailure = f, (items) => announcements = items);

    if (listFailure is CourseAccessRevokedFailure) {
      return Left(listFailure!);
    }
    if (announcements == null) {
      final cached = announcementRepository.getCachedAnnouncementsSync(
        courseId,
      );
      if (cached == null) {
        return Left(listFailure ?? const ServerFailure());
      }
      announcements = cached.items;
    }

    final hydrated = <CourseAnnouncement>[];
    for (final announcement in announcements!) {
      if (cancelSignal?.isCancelled == true) {
        return const Left(OfflineVaultCancelledFailure());
      }
      if (announcement.needsDetailFetchForAttachments) {
        final detailRes = await announcementRepository.getAnnouncementDetail(
          courseId,
          announcement.id,
        );
        Failure? detailFailure;
        CourseAnnouncement? detailItem;
        detailRes.fold((f) => detailFailure = f, (d) => detailItem = d);
        if (detailFailure is CourseAccessRevokedFailure) {
          return Left(detailFailure!);
        }
        if (detailItem != null) {
          hydrated.add(detailItem!);
        } else if (detailFailure != null) {
          return Left(detailFailure!);
        }
      } else {
        hydrated.add(announcement);
      }
    }

    onMetadataCount?.call(hydrated.length);

    final targets = <VaultTargetItem>[];
    final seenIds = <String>{};
    for (final announcement in hydrated) {
      final attachments = announcement.attachments ?? const [];
      for (final att in attachments) {
        if (!seenIds.add(att.id)) continue;
        targets.add(
          VaultTargetItem(
            itemId: att.id,
            scope: OfflineVaultTab.announcements.scopeSegment,
            endpointPath: ApiConstants.announcementAttachmentDownload(
              courseId,
              announcement.id,
              att.id,
            ),
            fileName: att.fileName,
            fileExtension: att.fileExtension,
            fileSizeBytes: att.fileSize,
          ),
        );
      }
    }
    return Right(targets);
  }

  static Future<Either<Failure, List<VaultTargetItem>>> discoverContentItems({
    required String courseId,
    required ICourseContentRepository contentRepository,
    void Function(int count)? onMetadataCount,
  }) async {
    final listResult = await contentRepository.getModulesWithContent(
      courseId,
      forceRefresh: true,
    );
    List<MaterialModule>? modules;
    Failure? failure;
    listResult.fold((f) => failure = f, (items) => modules = items);

    if (failure is CourseAccessRevokedFailure) {
      return Left(failure!);
    }
    if (modules == null) {
      final cached = contentRepository.getCachedContentSync(courseId);
      if (cached == null) {
        return Left(failure ?? const ServerFailure());
      }
      modules = cached.items;
    }

    onMetadataCount?.call(modules!.length);

    final targets = <VaultTargetItem>[];
    final seenIds = <String>{};
    for (final module in modules!) {
      for (final material in module.materials) {
        if (!seenIds.add(material.id)) continue;
        targets.add(
          VaultTargetItem(
            itemId: material.id,
            scope: OfflineVaultTab.content.scopeSegment,
            endpointPath: ApiConstants.moduleMaterialDownload(
              courseId,
              material.moduleId,
              material.id,
              inlineView: true,
            ),
            fileName: material.fileName,
            fileExtension: material.normalizedExtension,
            fileSizeBytes: material.fileSize,
          ),
        );
      }
    }
    return Right(targets);
  }
}
