import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/course_offline_vault_cubit.dart';
import '../bloc/course_offline_vault_state.dart';
import 'course_offline_vault_sheet_parts.dart';
import 'course_offline_vault_tab_picker.dart';

/// Modal bottom sheet for managing a course's AES-256-GCM encrypted `.gbenc`
/// offline vault copy (all tabs vs. selected tabs, progress, and purge).
class CourseOfflineVaultSheet extends StatelessWidget {
  final CourseDetail course;

  const CourseOfflineVaultSheet({super.key, required this.course});

  static Future<void> show(
    BuildContext context, {
    required CourseDetail course,
    required CourseOfflineVaultCubit cubit,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (_) => BlocProvider<CourseOfflineVaultCubit>.value(
        value: cubit,
        child: CourseOfflineVaultSheet(course: course),
      ),
    );
  }

  /// Displays completion/cancel/quota/error snackbars for [state] on whichever
  /// route is currently topmost (sheet or workspace banner host).
  static void handleFeedback(
    BuildContext context,
    CourseOfflineVaultState state,
    CourseOfflineVaultCubit cubit, {
    VoidCallback? onAccessRevoked,
  }) {
    final l10n = context.l10n;
    if (state.accessRevoked) {
      onAccessRevoked?.call();
      return;
    }
    if (state.wasCancelled) {
      SnackBarUtils.showInfo(context, l10n.offlineVaultCancelledToast);
      cubit.clearFeedback();
      return;
    }
    if (state.wasRemoved) {
      SnackBarUtils.showSuccess(context, l10n.offlineVaultRemovedToast);
      cubit.clearFeedback();
      return;
    }
    if (state.quotaExceeded) {
      SnackBarUtils.showError(context, l10n.offlineVaultQuotaExceededError);
      cubit.clearFeedback();
      return;
    }
    final result = state.lastResult;
    if (result != null) {
      if (result.failedItemNames.isNotEmpty) {
        SnackBarUtils.showError(
          context,
          l10n.offlineVaultPartialErrorToast(result.failedItemNames.length),
        );
      } else {
        SnackBarUtils.showSuccess(
          context,
          l10n.offlineVaultSyncSuccessToast(result.summary.totalItemCount),
        );
      }
      cubit.clearFeedback();
      return;
    }
    if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
      SnackBarUtils.showError(context, state.errorMessage!);
      cubit.clearFeedback();
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    CourseOfflineVaultCubit cubit,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.offlineVaultRemoveConfirmTitle,
      message: l10n.offlineVaultRemoveConfirmMessage(course.courseName),
      confirmLabel: l10n.offlineVaultRemoveAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    await cubit.removeOfflineCopy();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CourseOfflineVaultCubit>();

    return BlocConsumer<CourseOfflineVaultCubit, CourseOfflineVaultState>(
      listenWhen: (prev, curr) =>
          prev.feedbackTimestamp != curr.feedbackTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        handleFeedback(
          context,
          state,
          cubit,
          onAccessRevoked: () {
            SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
            Navigator.of(context).pop();
          },
        );
      },
      builder: (context, state) {
        final summary = state.summary;
        final isDownloading = state.isDownloading;
        final canStart = !isDownloading && state.effectiveTabs.isNotEmpty;

        return AppBottomSheetSurface(
          maxHeightFactor: 0.9,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VaultSheetHeader(
                title: l10n.offlineVaultSheetTitle,
                subtitle: l10n.offlineVaultSheetSubtitle,
                onClose: () => Navigator.of(context).pop(),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (summary != null && summary.isSaved) ...[
                        VaultStorageSummaryCard(
                          summary: summary,
                          totalVaultUsageBytes: state.totalVaultUsageBytes,
                          isNearQuota: state.isNearQuota,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (isDownloading)
                        VaultSyncProgressCard(
                          progress: state.progress,
                          isPreparing:
                              state.status ==
                              CourseOfflineVaultStatus.preparing,
                          onCancel: cubit.cancelSync,
                        )
                      else ...[
                        VaultScopeOptionCard(
                          key: const Key('offline_scope_all_card'),
                          title: l10n.offlineVaultScopeAllTitle,
                          subtitle: l10n.offlineVaultScopeAllSubtitle,
                          selected:
                              state.scopeMode == CourseOfflineScopeMode.allTabs,
                          onTap: () => cubit.setScopeMode(
                            CourseOfflineScopeMode.allTabs,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        VaultScopeOptionCard(
                          key: const Key('offline_scope_custom_card'),
                          title: l10n.offlineVaultScopeCustomTitle,
                          subtitle: l10n.offlineVaultScopeCustomSubtitle,
                          selected:
                              state.scopeMode ==
                              CourseOfflineScopeMode.specificTabs,
                          trailingChevronRotated:
                              state.scopeMode ==
                              CourseOfflineScopeMode.specificTabs,
                          onTap: () => cubit.setScopeMode(
                            CourseOfflineScopeMode.specificTabs,
                          ),
                        ),
                        ClipRect(
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: AlignmentDirectional.topCenter,
                            child:
                                state.scopeMode ==
                                    CourseOfflineScopeMode.specificTabs
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.sm,
                                    ),
                                    child: VaultTabPickerList(
                                      selectedTabs: state.selectedTabs,
                                      summary: summary,
                                      onToggle: cubit.toggleTab,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      AppActionButton(
                        key: const Key('offline_vault_primary_action'),
                        label: summary?.isSaved == true
                            ? l10n.offlineVaultSyncAction
                            : l10n.offlineVaultSaveAction,
                        icon: summary?.isSaved == true
                            ? AppIcons.sync
                            : AppIcons.offlineDownload,
                        isLoading: isDownloading,
                        onPressed: canStart ? cubit.startSync : null,
                      ),
                      if (summary?.isSaved == true && !isDownloading) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AppActionButton(
                          key: const Key('offline_vault_remove_action'),
                          label: l10n.offlineVaultRemoveAction,
                          icon: AppIcons.trash,
                          variant: AppButtonVariant.danger,
                          onPressed: () => _confirmRemove(context, cubit),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
