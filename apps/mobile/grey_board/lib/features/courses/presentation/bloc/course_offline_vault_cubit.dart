import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/offline_vault_entities.dart';
import '../../domain/repositories/i_course_offline_vault_repository.dart';
import 'course_offline_vault_state.dart';

class CourseOfflineVaultCubitParams {
  final String courseId;

  const CourseOfflineVaultCubitParams({required this.courseId});
}

/// Manages course-scoped encrypted `.gbenc` offline vault state, live batch
/// progress, tab selection, cancellation, and storage cleanup.
class CourseOfflineVaultCubit extends Cubit<CourseOfflineVaultState> {
  final String courseId;
  final ICourseOfflineVaultRepository repository;

  StreamSubscription<OfflineVaultCourseSummary?>? _summarySub;
  OfflineSyncCancelSignal? _activeCancelSignal;

  CourseOfflineVaultCubit({required this.courseId, required this.repository})
    : super(_seedInitialState(repository: repository, courseId: courseId)) {
    _summarySub = repository.watchCourseSummary(courseId).listen((summary) {
      if (isClosed || state.isDownloading) return;
      final nextStatus = (summary?.isSaved == true)
          ? CourseOfflineVaultStatus.saved
          : CourseOfflineVaultStatus.idle;
      emit(
        state.copyWith(
          status: nextStatus,
          summary: FieldUpdate<OfflineVaultCourseSummary?>(summary),
        ),
      );
      unawaited(loadUsage());
    });
    unawaited(loadUsage());
  }

  static CourseOfflineVaultState _seedInitialState({
    required ICourseOfflineVaultRepository repository,
    required String courseId,
  }) {
    final summary = repository.getCourseSummarySync(courseId);
    if (summary == null || !summary.isSaved) {
      return const CourseOfflineVaultState();
    }
    final allTabs = OfflineVaultTab.values.toSet();
    final isAll =
        summary.savedTabs.length == allTabs.length &&
        summary.savedTabs.containsAll(allTabs);
    return CourseOfflineVaultState(
      status: CourseOfflineVaultStatus.saved,
      summary: summary,
      scopeMode: isAll
          ? CourseOfflineScopeMode.allTabs
          : CourseOfflineScopeMode.specificTabs,
      selectedTabs: summary.savedTabs.isNotEmpty ? summary.savedTabs : allTabs,
    );
  }

  Future<void> loadUsage() async {
    final used = await repository.getTotalVaultUsageBytes();
    if (isClosed) return;
    emit(state.copyWith(totalVaultUsageBytes: used));
  }

  void setScopeMode(CourseOfflineScopeMode mode) {
    if (state.isDownloading || state.scopeMode == mode) return;
    emit(state.copyWith(scopeMode: mode));
  }

  void toggleTab(OfflineVaultTab tab) {
    if (state.isDownloading) return;
    final next = Set<OfflineVaultTab>.of(state.selectedTabs);
    if (!next.remove(tab)) {
      next.add(tab);
    }
    emit(state.copyWith(selectedTabs: next));
  }

  Future<void> startSync() async {
    if (state.isDownloading) return;
    final tabs = state.effectiveTabs;
    if (tabs.isEmpty) return;

    final signal = OfflineSyncCancelSignal();
    _activeCancelSignal = signal;

    emit(
      state.clearedFeedback().copyWith(
        status: CourseOfflineVaultStatus.preparing,
        progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
      ),
    );

    final result = await repository.syncCourseTabs(
      courseId: courseId,
      tabs: tabs,
      cancelSignal: signal,
      onProgress: (batchProgress) {
        if (isClosed || signal.isCancelled) return;
        emit(
          state.copyWith(
            status: CourseOfflineVaultStatus.downloading,
            progress: FieldUpdate<OfflineVaultBatchProgress?>(batchProgress),
            totalVaultUsageBytes: batchProgress.usedVaultBytes > 0
                ? batchProgress.usedVaultBytes
                : state.totalVaultUsageBytes,
          ),
        );
      },
    );

    if (identical(_activeCancelSignal, signal)) {
      _activeCancelSignal = null;
    }
    if (isClosed) return;

    final refreshedSummary = repository.getCourseSummarySync(courseId);
    final refreshedUsage = await repository.getTotalVaultUsageBytes();
    if (isClosed) return;

    final now = FieldUpdate<DateTime?>(DateTime.now());
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              status: CourseOfflineVaultStatus.idle,
              summary: const FieldUpdate<OfflineVaultCourseSummary?>(null),
              progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
              totalVaultUsageBytes: refreshedUsage,
              accessRevoked: true,
              errorMessage: FieldUpdate<String?>(failure.message),
              feedbackTimestamp: now,
            ),
          );
          return;
        }
        if (failure is OfflineVaultCancelledFailure) {
          emit(
            state.copyWith(
              status: refreshedSummary?.isSaved == true
                  ? CourseOfflineVaultStatus.saved
                  : CourseOfflineVaultStatus.idle,
              summary: FieldUpdate<OfflineVaultCourseSummary?>(
                refreshedSummary,
              ),
              progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
              totalVaultUsageBytes: refreshedUsage,
              wasCancelled: true,
              feedbackTimestamp: now,
            ),
          );
          return;
        }
        if (failure is OfflineVaultQuotaFailure) {
          emit(
            state.copyWith(
              status: refreshedSummary?.isSaved == true
                  ? CourseOfflineVaultStatus.saved
                  : CourseOfflineVaultStatus.idle,
              summary: FieldUpdate<OfflineVaultCourseSummary?>(
                refreshedSummary,
              ),
              progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
              totalVaultUsageBytes: failure.usedBytes,
              quotaExceeded: true,
              errorMessage: FieldUpdate<String?>(failure.message),
              feedbackTimestamp: now,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: refreshedSummary?.isSaved == true
                ? CourseOfflineVaultStatus.partialError
                : CourseOfflineVaultStatus.idle,
            summary: FieldUpdate<OfflineVaultCourseSummary?>(refreshedSummary),
            progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
            totalVaultUsageBytes: refreshedUsage,
            errorMessage: FieldUpdate<String?>(failure.message),
            feedbackTimestamp: now,
          ),
        );
      },
      (syncResult) {
        final hasPartialErrors = syncResult.failedItemNames.isNotEmpty;
        emit(
          state.copyWith(
            status: hasPartialErrors
                ? CourseOfflineVaultStatus.partialError
                : CourseOfflineVaultStatus.saved,
            summary: FieldUpdate<OfflineVaultCourseSummary?>(
              syncResult.summary,
            ),
            progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
            totalVaultUsageBytes: refreshedUsage,
            lastResult: FieldUpdate<OfflineVaultSyncResult?>(syncResult),
            feedbackTimestamp: now,
          ),
        );
      },
    );
  }

  void cancelSync() {
    _activeCancelSignal?.cancel();
  }

  Future<void> removeOfflineCopy({Set<OfflineVaultTab>? tabsOnly}) async {
    if (state.isDownloading) {
      cancelSync();
    }
    final result = await repository.removeOfflineCopy(
      courseId: courseId,
      tabsOnly: tabsOnly,
    );
    if (isClosed) return;

    final refreshedSummary = repository.getCourseSummarySync(courseId);
    final refreshedUsage = await repository.getTotalVaultUsageBytes();
    if (isClosed) return;

    final now = FieldUpdate<DateTime?>(DateTime.now());
    result.fold(
      (failure) {
        emit(
          state.copyWith(
            errorMessage: FieldUpdate<String?>(failure.message),
            feedbackTimestamp: now,
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            status: refreshedSummary?.isSaved == true
                ? CourseOfflineVaultStatus.saved
                : CourseOfflineVaultStatus.idle,
            summary: FieldUpdate<OfflineVaultCourseSummary?>(refreshedSummary),
            progress: const FieldUpdate<OfflineVaultBatchProgress?>(null),
            totalVaultUsageBytes: refreshedUsage,
            wasRemoved: true,
            feedbackTimestamp: now,
          ),
        );
      },
    );
  }

  void clearFeedback() {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    _activeCancelSignal?.cancel();
    await _summarySub?.cancel();
    return super.close();
  }
}
