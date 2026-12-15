import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../domain/entities/offline_vault_entities.dart';
import '../utils/content_ui_helper.dart';

class VaultSheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onClose;

  const VaultSheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(AppIcons.clear, size: 20),
                onPressed: onClose,
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(AppIcons.lock, size: 18, color: theme.colorScheme.onSurface),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            child: Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VaultStorageSummaryCard extends StatelessWidget {
  final OfflineVaultCourseSummary summary;
  final int totalVaultUsageBytes;
  final bool isNearQuota;

  const VaultStorageSummaryCard({
    super.key,
    required this.summary,
    required this.totalVaultUsageBytes,
    required this.isNearQuota,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final courseSize = ContentUiHelper.formatFileSize(
      summary.totalEncryptedBytes,
    );
    final totalUsed = ContentUiHelper.formatFileSize(totalVaultUsageBytes);
    final totalLimit = ContentUiHelper.formatFileSize(
      MediaLimits.offlineVaultHardLimitBytes,
    );

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(AppIcons.checkmarkCircle, size: 18, color: cs.primary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.offlineVaultStorageSummaryTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.offlineVaultCourseSizeLabel(courseSize),
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.offlineVaultTotalUsageLabel(totalUsed, totalLimit),
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          if (isNearQuota) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.statusWarning, size: 16, color: cs.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.offlineVaultNearQuotaWarning,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class VaultSyncProgressCard extends StatelessWidget {
  final OfflineVaultBatchProgress? progress;
  final bool isPreparing;
  final VoidCallback onCancel;

  const VaultSyncProgressCard({
    super.key,
    required this.progress,
    required this.isPreparing,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final p = progress;
    final showDeterminate = !isPreparing && p != null && p.totalItems > 0;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  showDeterminate
                      ? l10n.offlineVaultProgressItems(
                          p.completedItems,
                          p.totalItems,
                        )
                      : l10n.offlineVaultProgressPreparing,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (showDeterminate)
                Text(
                  l10n.offlineBannerActionProgress(p.percent),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: showDeterminate ? p.overallFraction : null,
            ),
          ),
          if (p != null && p.currentFileName.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '\u2066${p.currentFileName}\u2069',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (p.currentItemTotalBytes > 0) ...[
              const SizedBox(height: 2),
              Text(
                l10n.offlineVaultProgressBytes(
                  ContentUiHelper.formatFileSize(p.currentItemReceivedBytes),
                  ContentUiHelper.formatFileSize(p.currentItemTotalBytes),
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          AppActionButton(
            key: const Key('offline_vault_cancel_action'),
            label: l10n.offlineVaultCancelAction,
            variant: AppButtonVariant.outline,
            height: 40,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

class VaultScopeOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final bool? trailingChevronRotated;
  final VoidCallback onTap;

  const VaultScopeOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailingChevronRotated,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final selectedBg = Color.alphaBlend(
      cs.primary.withValues(alpha: isDark ? 0.05 : 0.04),
      isDark ? cs.surfaceContainerHigh : cs.surfaceContainerLowest,
    );

    return Material(
      color: selected ? selectedBg : cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(
          color: selected ? cs.primary : cs.outlineVariant,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _RadioIndicator(selected: selected),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: cs.onSurface,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingChevronRotated != null)
                AnimatedRotation(
                  turns: trailingChevronRotated! ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    AppIcons.chevronDown,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioIndicator extends StatelessWidget {
  final bool selected;

  const _RadioIndicator({required this.selected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (selected) {
      return Container(
        key: const Key('offline_scope_indicator_selected'),
        width: 20,
        height: 20,
        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary),
        alignment: Alignment.center,
        child: Icon(AppIcons.check, size: 13, color: cs.onPrimary),
      );
    }
    return Container(
      key: const Key('offline_scope_indicator_unselected'),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: cs.outline, width: 1.5),
      ),
    );
  }
}

class VaultTabPickerList extends StatelessWidget {
  final Set<OfflineVaultTab> selectedTabs;
  final OfflineVaultCourseSummary? summary;
  final ValueChanged<OfflineVaultTab> onToggle;

  const VaultTabPickerList({
    super.key,
    required this.selectedTabs,
    required this.summary,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return AppContentCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tab in OfflineVaultTab.values)
            CheckboxListTile(
              key: Key('offline_tab_checkbox_${tab.scopeSegment}'),
              value: selectedTabs.contains(tab),
              onChanged: (_) => onToggle(tab),
              controlAffinity: ListTileControlAffinity.leading,
              secondary: Icon(
                tab == OfflineVaultTab.announcements
                    ? AppIcons.announcements
                    : AppIcons.content,
                size: 20,
                color: cs.onSurfaceVariant,
              ),
              title: Text(
                tab == OfflineVaultTab.announcements
                    ? l10n.courseTabAnnouncements
                    : l10n.courseTabContent,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                summary != null && summary!.savedTabs.contains(tab)
                    ? l10n.offlineVaultTabSavedCount(summary!.countForTab(tab))
                    : (tab == OfflineVaultTab.announcements
                          ? l10n.offlineVaultTabAnnouncementsDesc
                          : l10n.offlineVaultTabContentDesc),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
