import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';

/// Waitlist selection header & animated bulk-action toolbar.
class PeopleWaitlistBulkBar extends StatelessWidget {
  final int totalCount;
  final int selectedCount;
  final bool isSelectionMode;
  final bool isSubmitting;
  final VoidCallback onToggleSelectionMode;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onAcceptSelected;
  final VoidCallback onRejectSelected;

  const PeopleWaitlistBulkBar({
    super.key,
    required this.totalCount,
    required this.selectedCount,
    required this.isSelectionMode,
    required this.isSubmitting,
    required this.onToggleSelectionMode,
    required this.onToggleSelectAll,
    required this.onAcceptSelected,
    required this.onRejectSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final allSelected = totalCount > 0 && selectedCount == totalCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.peopleWaitlistSection,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (totalCount > 0) ...[
              if (isSelectionMode)
                TextButton.icon(
                  key: const Key('people_waitlist_select_all'),
                  onPressed: isSubmitting ? null : onToggleSelectAll,
                  icon: Icon(
                    allSelected ? AppIcons.clear : AppIcons.selectAll,
                    size: 16,
                  ),
                  label: Text(
                    allSelected
                        ? l10n.peopleClearSelectionAction
                        : l10n.peopleSelectAllAction,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              OutlinedButton.icon(
                key: const Key('people_waitlist_toggle_select'),
                onPressed: isSubmitting ? null : onToggleSelectionMode,
                icon: Icon(
                  isSelectionMode ? AppIcons.close : AppIcons.checklist,
                  size: 16,
                ),
                label: Text(
                  isSelectionMode ? l10n.cancel : l10n.peopleSelectModeAction,
                ),
              ),
            ],
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: ClipRect(
            child: isSelectionMode && selectedCount > 0
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: AppContentCard(
                      key: const Key('people_waitlist_bulk_toolbar'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.peopleSelectedCount(selectedCount),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: AppActionButton(
                                  key: const Key('people_bulk_reject_button'),
                                  label: l10n.peopleRejectSelectedAction,
                                  icon: AppIcons.close,
                                  variant: AppButtonVariant.danger,
                                  height: 42,
                                  isLoading: isSubmitting,
                                  onPressed: isSubmitting
                                      ? null
                                      : onRejectSelected,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppActionButton(
                                  key: const Key('people_bulk_accept_button'),
                                  label: l10n.peopleAcceptSelectedAction,
                                  icon: AppIcons.check,
                                  variant: AppButtonVariant.primary,
                                  height: 42,
                                  isLoading: isSubmitting,
                                  onPressed: isSubmitting
                                      ? null
                                      : onAcceptSelected,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
