import 'package:equatable/equatable.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/offline_vault_entities.dart';

enum CourseOfflineScopeMode { allTabs, specificTabs }

enum CourseOfflineVaultStatus {
  idle,
  preparing,
  downloading,
  saved,
  partialError,
}

class CourseOfflineVaultState extends Equatable {
  final CourseOfflineVaultStatus status;
  final OfflineVaultCourseSummary? summary;
  final CourseOfflineScopeMode scopeMode;
  final Set<OfflineVaultTab> selectedTabs;
  final OfflineVaultBatchProgress? progress;
  final int totalVaultUsageBytes;
  final OfflineVaultSyncResult? lastResult;
  final bool accessRevoked;
  final bool quotaExceeded;
  final bool wasCancelled;
  final bool wasRemoved;
  final String? errorMessage;
  final DateTime? feedbackTimestamp;

  const CourseOfflineVaultState({
    this.status = CourseOfflineVaultStatus.idle,
    this.summary,
    this.scopeMode = CourseOfflineScopeMode.allTabs,
    this.selectedTabs = const <OfflineVaultTab>{
      OfflineVaultTab.announcements,
      OfflineVaultTab.classwork,
      OfflineVaultTab.content,
    },
    this.progress,
    this.totalVaultUsageBytes = 0,
    this.lastResult,
    this.accessRevoked = false,
    this.quotaExceeded = false,
    this.wasCancelled = false,
    this.wasRemoved = false,
    this.errorMessage,
    this.feedbackTimestamp,
  });

  bool get isDownloading =>
      status == CourseOfflineVaultStatus.preparing ||
      status == CourseOfflineVaultStatus.downloading;

  bool get isSaved => summary?.isSaved == true;

  bool get isNearQuota =>
      totalVaultUsageBytes >= MediaLimits.offlineVaultSoftWarningBytes;

  int get progressPercent => progress?.percent ?? 0;

  Set<OfflineVaultTab> get effectiveTabs =>
      scopeMode == CourseOfflineScopeMode.allTabs
      ? OfflineVaultTab.values.toSet()
      : selectedTabs;

  CourseOfflineVaultState copyWith({
    CourseOfflineVaultStatus? status,
    FieldUpdate<OfflineVaultCourseSummary?>? summary,
    CourseOfflineScopeMode? scopeMode,
    Set<OfflineVaultTab>? selectedTabs,
    FieldUpdate<OfflineVaultBatchProgress?>? progress,
    int? totalVaultUsageBytes,
    FieldUpdate<OfflineVaultSyncResult?>? lastResult,
    bool? accessRevoked,
    bool? quotaExceeded,
    bool? wasCancelled,
    bool? wasRemoved,
    FieldUpdate<String?>? errorMessage,
    FieldUpdate<DateTime?>? feedbackTimestamp,
  }) {
    return CourseOfflineVaultState(
      status: status ?? this.status,
      summary: summary != null ? summary.value : this.summary,
      scopeMode: scopeMode ?? this.scopeMode,
      selectedTabs: selectedTabs ?? this.selectedTabs,
      progress: progress != null ? progress.value : this.progress,
      totalVaultUsageBytes: totalVaultUsageBytes ?? this.totalVaultUsageBytes,
      lastResult: lastResult != null ? lastResult.value : this.lastResult,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      quotaExceeded: quotaExceeded ?? this.quotaExceeded,
      wasCancelled: wasCancelled ?? this.wasCancelled,
      wasRemoved: wasRemoved ?? this.wasRemoved,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      feedbackTimestamp: feedbackTimestamp != null
          ? feedbackTimestamp.value
          : this.feedbackTimestamp,
    );
  }

  CourseOfflineVaultState clearedFeedback() => copyWith(
    lastResult: const FieldUpdate<OfflineVaultSyncResult?>(null),
    quotaExceeded: false,
    wasCancelled: false,
    wasRemoved: false,
    errorMessage: const FieldUpdate<String?>(null),
    feedbackTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    summary,
    scopeMode,
    selectedTabs,
    progress,
    totalVaultUsageBytes,
    lastResult,
    accessRevoked,
    quotaExceeded,
    wasCancelled,
    wasRemoved,
    errorMessage,
    feedbackTimestamp,
  ];
}
