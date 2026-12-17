import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../domain/entities/offline_vault_entities.dart';

/// Per-tab selector list inside [CourseOfflineVaultSheet] displaying live file
/// counts or metadata-synced badges across Announcements, Classwork, & Content.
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
                _tabIcon(tab),
                size: 20,
                color: cs.onSurfaceVariant,
              ),
              title: Text(
                _tabTitle(tab, l10n),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                _tabSubtitle(tab, l10n),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _tabIcon(OfflineVaultTab tab) => switch (tab) {
    OfflineVaultTab.announcements => AppIcons.announcements,
    OfflineVaultTab.classwork => AppIcons.classwork,
    OfflineVaultTab.content => AppIcons.content,
  };

  String _tabTitle(OfflineVaultTab tab, AppLocalizations l10n) => switch (tab) {
    OfflineVaultTab.announcements => l10n.courseTabAnnouncements,
    OfflineVaultTab.classwork => l10n.courseTabClasswork,
    OfflineVaultTab.content => l10n.courseTabContent,
  };

  String _tabSubtitle(OfflineVaultTab tab, AppLocalizations l10n) {
    final current = summary;
    if (current != null && current.savedTabs.contains(tab)) {
      final fileCount = current.countForTab(tab);
      final metaCount = current.metadataCountForTab(tab);
      if (fileCount == 0 && metaCount > 0) {
        return l10n.offlineVaultTabMetadataSaved(metaCount);
      }
      return l10n.offlineVaultTabSavedCount(fileCount);
    }
    return switch (tab) {
      OfflineVaultTab.announcements => l10n.offlineVaultTabAnnouncementsDesc,
      OfflineVaultTab.classwork => l10n.offlineVaultTabClassworkDesc,
      OfflineVaultTab.content => l10n.offlineVaultTabContentDesc,
    };
  }
}
