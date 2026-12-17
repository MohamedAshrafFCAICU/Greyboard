import 'package:equatable/equatable.dart';

/// Course workspace tabs eligible for encrypted offline `.gbenc` storage.
enum OfflineVaultTab {
  announcements('announcements'),
  classwork('classwork'),
  content('content');

  final String scopeSegment;

  const OfflineVaultTab(this.scopeSegment);

  static OfflineVaultTab? fromScope(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final tab in values) {
      if (tab.scopeSegment == lower) return tab;
    }
    return null;
  }
}

/// Pure-Dart cooperative cancellation signal for offline vault batch syncs.
class OfflineSyncCancelSignal {
  bool _isCancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _isCancelled;

  void addListener(void Function() listener) {
    if (_isCancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final snapshot = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final listener in snapshot) {
      listener();
    }
  }
}

/// Read-only per-course summary of offline-saved tabs and encrypted disk footprint.
class OfflineVaultCourseSummary extends Equatable {
  final String courseId;
  final Set<OfflineVaultTab> savedTabs;
  final Map<OfflineVaultTab, int> perTabItemCounts;
  final Map<OfflineVaultTab, int> perTabMetadataCounts;
  final int totalOriginalBytes;
  final int totalEncryptedBytes;
  final DateTime? lastSyncedAt;

  const OfflineVaultCourseSummary({
    required this.courseId,
    required this.savedTabs,
    required this.perTabItemCounts,
    this.perTabMetadataCounts = const <OfflineVaultTab, int>{},
    required this.totalOriginalBytes,
    required this.totalEncryptedBytes,
    this.lastSyncedAt,
  });

  bool get isSaved => savedTabs.isNotEmpty || totalItemCount > 0;

  int get totalItemCount =>
      perTabItemCounts.values.fold<int>(0, (sum, count) => sum + count);

  int countForTab(OfflineVaultTab tab) => perTabItemCounts[tab] ?? 0;

  int metadataCountForTab(OfflineVaultTab tab) =>
      perTabMetadataCounts[tab] ?? 0;

  @override
  List<Object?> get props => [
    courseId,
    savedTabs,
    perTabItemCounts,
    perTabMetadataCounts,
    totalOriginalBytes,
    totalEncryptedBytes,
    lastSyncedAt,
  ];
}

/// Live batch sync progress snapshot surfaced cleanly to the banner and sheet.
class OfflineVaultBatchProgress extends Equatable {
  final int completedItems;
  final int totalItems;
  final String currentFileName;
  final int currentItemReceivedBytes;
  final int currentItemTotalBytes;
  final int usedVaultBytes;
  final int quotaLimitBytes;

  const OfflineVaultBatchProgress({
    required this.completedItems,
    required this.totalItems,
    this.currentFileName = '',
    this.currentItemReceivedBytes = 0,
    this.currentItemTotalBytes = 0,
    this.usedVaultBytes = 0,
    this.quotaLimitBytes = 0,
  });

  double get overallFraction {
    if (totalItems <= 0) return 0.0;
    final currentRatio = currentItemTotalBytes > 0
        ? (currentItemReceivedBytes / currentItemTotalBytes).clamp(0.0, 1.0)
        : 0.0;
    final raw = (completedItems + currentRatio) / totalItems;
    return raw.clamp(0.0, 1.0);
  }

  int get percent => (overallFraction * 100).round().clamp(0, 100);

  @override
  List<Object?> get props => [
    completedItems,
    totalItems,
    currentFileName,
    currentItemReceivedBytes,
    currentItemTotalBytes,
    usedVaultBytes,
    quotaLimitBytes,
  ];
}

/// Outcome returned after completing an incremental offline sync batch.
class OfflineVaultSyncResult extends Equatable {
  final OfflineVaultCourseSummary summary;
  final int downloadedCount;
  final int skippedCount;
  final int prunedCount;
  final List<String> failedItemNames;

  const OfflineVaultSyncResult({
    required this.summary,
    required this.downloadedCount,
    required this.skippedCount,
    required this.prunedCount,
    this.failedItemNames = const <String>[],
  });

  @override
  List<Object?> get props => [
    summary,
    downloadedCount,
    skippedCount,
    prunedCount,
    failedItemNames,
  ];
}
