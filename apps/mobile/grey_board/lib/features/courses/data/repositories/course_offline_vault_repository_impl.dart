import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/encrypted_course_vault_service.dart';
import '../../../../core/services/offline_vault_manifest.dart';
import '../../domain/entities/offline_vault_entities.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../../domain/repositories/i_course_calendar_repository.dart';
import '../../domain/repositories/i_course_content_repository.dart';
import '../../domain/repositories/i_course_live_sessions_repository.dart';
import '../../domain/repositories/i_course_offline_vault_repository.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import 'offline_vault_classwork_discovery.dart';
import 'offline_vault_discovery_helper.dart';

/// Data implementation of [ICourseOfflineVaultRepository] orchestrating tab
/// discovery, incremental `.gbenc` encryption, quota enforcement, and selective
/// scope removal.
class CourseOfflineVaultRepositoryImpl
    implements ICourseOfflineVaultRepository {
  final EncryptedCourseVaultService vaultService;
  final IAnnouncementRepository announcementRepository;
  final ICourseContentRepository contentRepository;
  final ICourseRepository? courseRepository;
  final ICourseAssignmentsRepository? assignmentsRepository;
  final ICourseQuizzesRepository? quizzesRepository;
  final ICourseCalendarRepository? calendarRepository;
  final ICourseLiveSessionsRepository? liveSessionsRepository;

  const CourseOfflineVaultRepositoryImpl({
    required this.vaultService,
    required this.announcementRepository,
    required this.contentRepository,
    this.courseRepository,
    this.assignmentsRepository,
    this.quizzesRepository,
    this.calendarRepository,
    this.liveSessionsRepository,
  });

  @override
  OfflineVaultCourseSummary? getCourseSummarySync(String courseId) {
    final manifest = vaultService.getCourseManifestSync(courseId);
    return manifest == null ? null : _toSummary(manifest);
  }

  @override
  Stream<OfflineVaultCourseSummary?> watchCourseSummary(String courseId) {
    final cId = courseId.trim();
    return vaultService.vaultChangedEvents
        .where((changedId) => changedId == cId)
        .map((_) => getCourseSummarySync(cId));
  }

  @override
  Future<int> getTotalVaultUsageBytes() =>
      vaultService.getTotalVaultUsageBytes();

  @override
  Future<Either<Failure, void>> removeOfflineCopy({
    required String courseId,
    Set<OfflineVaultTab>? tabsOnly,
  }) async {
    final cId = courseId.trim();
    if (cId.isEmpty) {
      return const Left(CacheFailure('Invalid course ID.'));
    }
    try {
      if (tabsOnly == null || tabsOnly.isEmpty) {
        await vaultService.deleteCourseVault(courseId: cId);
      } else {
        for (final tab in tabsOnly) {
          await vaultService.deleteVaultScope(
            courseId: cId,
            scope: tab.scopeSegment,
          );
        }
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, OfflineVaultSyncResult>> syncCourseTabs({
    required String courseId,
    required Set<OfflineVaultTab> tabs,
    OfflineSyncCancelSignal? cancelSignal,
    void Function(OfflineVaultBatchProgress progress)? onProgress,
  }) async {
    final cId = courseId.trim();
    if (cId.isEmpty || tabs.isEmpty) {
      return const Left(CacheFailure('Select at least one tab to save.'));
    }

    final cancelToken = _linkCancelSignal(cancelSignal);
    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    final targets = <VaultTargetItem>[];
    final selectedScopes = tabs.map((t) => t.scopeSegment).toSet();
    final metadataCounts = <String, int>{};
    final isAllTabs = tabs.containsAll(OfflineVaultTab.values);

    if (isAllTabs && courseRepository != null) {
      final metaRes =
          await OfflineVaultClassworkDiscovery.syncSafeCourseMetadata(
            courseId: cId,
            courseRepository: courseRepository!,
            calendarRepository: calendarRepository,
            liveSessionsRepository: liveSessionsRepository,
            cancelSignal: cancelSignal,
          );
      if (metaRes.isLeft()) {
        return Left(metaRes.fold((f) => f, (_) => const ServerFailure()));
      }
    }

    if (tabs.contains(OfflineVaultTab.announcements)) {
      final res = await OfflineVaultDiscoveryHelper.discoverAnnouncementItems(
        courseId: cId,
        announcementRepository: announcementRepository,
        cancelSignal: cancelSignal,
        onMetadataCount: (count) =>
            metadataCounts[OfflineVaultTab.announcements.scopeSegment] = count,
      );
      if (res.isLeft()) {
        return Left(res.fold((f) => f, (_) => const ServerFailure()));
      }
      targets.addAll(res.getOrElse(() => const []));
    }

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    if (tabs.contains(OfflineVaultTab.classwork) &&
        assignmentsRepository != null &&
        quizzesRepository != null) {
      final isInstructorOrCreator = await _resolveIsInstructorOrCreator(cId);
      if (cancelSignal?.isCancelled == true) {
        return const Left(OfflineVaultCancelledFailure());
      }
      final res = await OfflineVaultClassworkDiscovery.discoverClassworkTargets(
        courseId: cId,
        isInstructorOrCreator: isInstructorOrCreator,
        assignmentsRepository: assignmentsRepository!,
        quizzesRepository: quizzesRepository!,
        cancelSignal: cancelSignal,
      );
      if (res.isLeft()) {
        return Left(res.fold((f) => f, (_) => const ServerFailure()));
      }
      final discovered = res.getOrElse(
        () => const ClassworkDiscoveryResult(targets: [], metadataCount: 0),
      );
      targets.addAll(discovered.targets);
      metadataCounts[OfflineVaultTab.classwork.scopeSegment] =
          discovered.metadataCount;
    }

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    if (tabs.contains(OfflineVaultTab.content)) {
      final res = await OfflineVaultDiscoveryHelper.discoverContentItems(
        courseId: cId,
        contentRepository: contentRepository,
        onMetadataCount: (count) =>
            metadataCounts[OfflineVaultTab.content.scopeSegment] = count,
      );
      if (res.isLeft()) {
        return Left(res.fold((f) => f, (_) => const ServerFailure()));
      }
      targets.addAll(res.getOrElse(() => const []));
    }

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    final prunedCount = await _pruneRemovedServerItems(
      courseId: cId,
      selectedScopes: selectedScopes,
      targets: targets,
    );

    final manifest = vaultService.getCourseManifestSync(cId);
    final missing = <VaultTargetItem>[];
    var skippedCount = 0;

    for (final item in targets) {
      final existing = manifest?.itemsById[item.itemId];
      final matchesMetadata =
          existing != null &&
          existing.scope == item.scope &&
          existing.fileName == item.fileName &&
          (item.fileSizeBytes <= 0 ||
              existing.originalSizeBytes == item.fileSizeBytes);
      if (matchesMetadata &&
          await vaultService.hasItem(courseId: cId, itemId: item.itemId)) {
        skippedCount++;
      } else {
        missing.add(item);
      }
    }

    var usedBytes = await vaultService.getTotalVaultUsageBytes();
    final estimatedAdditional = missing.fold<int>(
      0,
      (sum, item) => sum + item.fileSizeBytes,
    );
    if (usedBytes + estimatedAdditional >
        MediaLimits.offlineVaultHardLimitBytes) {
      return Left(
        OfflineVaultQuotaFailure(
          usedBytes: usedBytes,
          estimatedAdditionalBytes: estimatedAdditional,
          limitBytes: MediaLimits.offlineVaultHardLimitBytes,
        ),
      );
    }

    final totalCount = targets.length;
    var completed = skippedCount;
    var downloadedCount = 0;
    final failedNames = <String>[];

    onProgress?.call(
      OfflineVaultBatchProgress(
        completedItems: completed,
        totalItems: totalCount,
        usedVaultBytes: usedBytes,
        quotaLimitBytes: MediaLimits.offlineVaultHardLimitBytes,
      ),
    );

    for (final item in missing) {
      if (cancelSignal?.isCancelled == true || cancelToken.isCancelled) {
        return const Left(OfflineVaultCancelledFailure());
      }
      onProgress?.call(
        OfflineVaultBatchProgress(
          completedItems: completed,
          totalItems: totalCount,
          currentFileName: item.fileName,
          currentItemTotalBytes: item.fileSizeBytes,
          usedVaultBytes: usedBytes,
          quotaLimitBytes: MediaLimits.offlineVaultHardLimitBytes,
        ),
      );

      try {
        final saved = await vaultService.downloadAndEncryptItem(
          courseId: cId,
          scope: item.scope,
          itemId: item.itemId,
          endpointPath: item.endpointPath,
          fileName: item.fileName,
          fileExtension: item.fileExtension,
          expectedSizeBytes: item.fileSizeBytes,
          cancelToken: cancelToken,
          onDownloadProgress: (received, total) {
            onProgress?.call(
              OfflineVaultBatchProgress(
                completedItems: completed,
                totalItems: totalCount,
                currentFileName: item.fileName,
                currentItemReceivedBytes: received,
                currentItemTotalBytes: total > 0 ? total : item.fileSizeBytes,
                usedVaultBytes: usedBytes,
                quotaLimitBytes: MediaLimits.offlineVaultHardLimitBytes,
              ),
            );
          },
        );
        downloadedCount++;
        completed++;
        usedBytes += saved.encryptedSizeBytes;
        onProgress?.call(
          OfflineVaultBatchProgress(
            completedItems: completed,
            totalItems: totalCount,
            currentFileName: item.fileName,
            currentItemReceivedBytes: saved.originalSizeBytes,
            currentItemTotalBytes: saved.originalSizeBytes,
            usedVaultBytes: usedBytes,
            quotaLimitBytes: MediaLimits.offlineVaultHardLimitBytes,
          ),
        );
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel || cancelToken.isCancelled) {
          return const Left(OfflineVaultCancelledFailure());
        }
        return Left(NetworkFailure(e.message ?? 'Network error during sync.'));
      } on CourseAccessRevokedException catch (e) {
        return Left(CourseAccessRevokedFailure(e.message));
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message));
      } on ServerException catch (e) {
        if (e.statusCode == null) {
          return Left(NetworkFailure(e.message));
        }
        failedNames.add(item.fileName);
        completed++;
      } catch (_) {
        failedNames.add(item.fileName);
        completed++;
      }
    }

    if (failedNames.isEmpty) {
      await vaultService.markTabsSaved(
        courseId: cId,
        tabs: selectedScopes,
        metadataCounts: metadataCounts,
      );
    }

    final finalManifest = vaultService.getCourseManifestSync(cId);
    final summary = finalManifest != null
        ? _toSummary(finalManifest)
        : OfflineVaultCourseSummary(
            courseId: cId,
            savedTabs: tabs,
            perTabItemCounts: const {},
            totalOriginalBytes: 0,
            totalEncryptedBytes: 0,
          );

    return Right(
      OfflineVaultSyncResult(
        summary: summary,
        downloadedCount: downloadedCount,
        skippedCount: skippedCount,
        prunedCount: prunedCount,
        failedItemNames: List<String>.unmodifiable(failedNames),
      ),
    );
  }

  Future<bool> _resolveIsInstructorOrCreator(String courseId) async {
    final repo = courseRepository;
    if (repo == null) return false;
    final cached = repo.getCachedCourseDetailSync(courseId);
    if (cached != null) return cached.isInstructorOrCreator;
    final res = await repo.getCourseDetail(courseId);
    return res.fold((_) => false, (detail) => detail.isInstructorOrCreator);
  }

  Future<int> _pruneRemovedServerItems({
    required String courseId,
    required Set<String> selectedScopes,
    required List<VaultTargetItem> targets,
  }) async {
    final existing = vaultService.getCourseManifestSync(courseId);
    if (existing == null || existing.itemsById.isEmpty) return 0;

    final targetIds = targets.map((e) => e.itemId).toSet();
    final staleIds = <String>[];
    for (final entry in existing.itemsById.entries) {
      if (selectedScopes.contains(entry.value.scope) &&
          !targetIds.contains(entry.key)) {
        staleIds.add(entry.key);
      }
    }
    if (staleIds.isEmpty) return 0;
    await vaultService.deleteVaultItems(courseId: courseId, itemIds: staleIds);
    return staleIds.length;
  }

  OfflineVaultCourseSummary _toSummary(OfflineVaultCourseManifest manifest) {
    final tabs = <OfflineVaultTab>{};
    for (final raw in manifest.savedTabs) {
      final tab = OfflineVaultTab.fromScope(raw);
      if (tab != null) tabs.add(tab);
    }
    final perTabCounts = <OfflineVaultTab, int>{
      for (final tab in OfflineVaultTab.values)
        if (manifest.countForScope(tab.scopeSegment) > 0 || tabs.contains(tab))
          tab: manifest.countForScope(tab.scopeSegment),
    };
    final perTabMetadataCounts = <OfflineVaultTab, int>{
      for (final tab in OfflineVaultTab.values)
        if (manifest.metadataCounts.containsKey(tab.scopeSegment))
          tab: manifest.metadataCountForScope(tab.scopeSegment),
    };
    return OfflineVaultCourseSummary(
      courseId: manifest.courseId,
      savedTabs: Set<OfflineVaultTab>.unmodifiable(tabs),
      perTabItemCounts: Map<OfflineVaultTab, int>.unmodifiable(perTabCounts),
      perTabMetadataCounts: Map<OfflineVaultTab, int>.unmodifiable(
        perTabMetadataCounts,
      ),
      totalOriginalBytes: manifest.totalOriginalBytes,
      totalEncryptedBytes: manifest.totalEncryptedBytes,
      lastSyncedAt: manifest.updatedAt,
    );
  }

  CancelToken _linkCancelSignal(OfflineSyncCancelSignal? signal) {
    final token = CancelToken();
    signal?.addListener(() {
      if (!token.isCancelled) token.cancel('Cancelled');
    });
    return token;
  }
}
