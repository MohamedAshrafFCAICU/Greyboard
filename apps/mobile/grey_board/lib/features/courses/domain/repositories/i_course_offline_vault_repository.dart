import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/offline_vault_entities.dart';

/// Pure-Dart domain repository managing encrypted `.gbenc` offline copies of
/// course tabs (*Announcements* attachments and *Course Content* materials).
abstract interface class ICourseOfflineVaultRepository {
  /// Synchronously returns the cached vault summary for [courseId], or `null`
  /// if no offline copy exists.
  OfflineVaultCourseSummary? getCourseSummarySync(String courseId);

  /// Emits updated summaries whenever `.gbenc` items or purges mutate
  /// [courseId]'s vault state.
  Stream<OfflineVaultCourseSummary?> watchCourseSummary(String courseId);

  /// Incrementally downloads & AES-256-GCM encrypts missing/updated items for
  /// [tabs] in [courseId], skipping unchanged items and pruning items removed on
  /// the server within the synced tabs.
  Future<Either<Failure, OfflineVaultSyncResult>> syncCourseTabs({
    required String courseId,
    required Set<OfflineVaultTab> tabs,
    OfflineSyncCancelSignal? cancelSignal,
    void Function(OfflineVaultBatchProgress progress)? onProgress,
  });

  /// Deletes encrypted offline items and metadata for [courseId] — either
  /// scoped strictly to [tabsOnly] or for the entire course when `null`.
  Future<Either<Failure, void>> removeOfflineCopy({
    required String courseId,
    Set<OfflineVaultTab>? tabsOnly,
  });

  /// Returns total disk bytes used across all offline courses for the active
  /// user (`greyboard_vault/<userId>/`).
  Future<int> getTotalVaultUsageBytes();
}
