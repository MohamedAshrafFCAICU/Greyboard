import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Compact starter showcase screen verifying core UI components on launch.
/// Replace this screen with your app's primary Home feature.
class HomePlaceholderScreen extends StatefulWidget {
  const HomePlaceholderScreen({super.key});

  @override
  State<HomePlaceholderScreen> createState() => _HomePlaceholderScreenState();
}

class _HomePlaceholderScreenState extends State<HomePlaceholderScreen> {
  final _textController = TextEditingController();
  final _numberController = TextEditingController();

  String _selectedOption = 'core';
  int _activeSegment = 0;
  bool _showSkeleton = false;

  @override
  void dispose() {
    _textController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _showConfirmDemo() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: context.l10n.confirm,
      message: context.l10n.appName,
      confirmLabel: context.l10n.confirm,
      cancelLabel: context.l10n.cancel,
      icon: AppIcons.check,
    );
    if (!mounted) return;
    if (confirmed) {
      SnackBarUtils.showSuccess(context, context.l10n.confirm);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
      children: [
        GlassContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.appName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  AppStatusBadge(
                    label: l10n.statusActive,
                    icon: AppIcons.checkmarkCircle,
                    variant: AppStatusBadgeVariant.success,
                  ),
                  AppStatusBadge(
                    label: l10n.offline,
                    icon: AppIcons.statusError,
                    variant: AppStatusBadgeVariant.warning,
                  ),
                  AppStatusBadge(
                    label: l10n.profileExclusive,
                    icon: AppIcons.appearance,
                    variant: AppStatusBadgeVariant.gold,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        AppSegmentedTabs<int>(
          activeValue: _activeSegment,
          onChanged: (value) => setState(() {
            _activeSegment = value;
          }),
          items: [
            AppSegmentedTabItem<int>(
              value: 0,
              label: l10n.themeLight,
              icon: AppIcons.themeLight,
            ),
            AppSegmentedTabItem<int>(
              value: 1,
              label: l10n.themeDarkOled,
              icon: AppIcons.themeDarkOled,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        AppContentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _textController,
                label: l10n.search,
                hintText: l10n.searchHint,
                prefixIcon: const Icon(AppIcons.search, size: 18),
              ),
              const SizedBox(height: AppSpacing.md),
              AppNumberField(
                controller: _numberController,
                label: 'Amount (0-9 / ٠-٩)',
                hint: '125.50',
                allowDecimal: true,
              ),
              const SizedBox(height: AppSpacing.md),
              AppDropdown<String>(
                label: l10n.appearance,
                hintText: l10n.appearance,
                value: _selectedOption,
                enableSearch: false,
                items: [
                  SelectionItem(value: 'core', label: l10n.themeMode),
                  SelectionItem(
                    value: 'signature',
                    label: l10n.signaturePalettes,
                  ),
                ],
                onChanged: (val) => setState(() => _selectedOption = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: AppActionButton(
                text: l10n.confirm,
                icon: AppIcons.check,
                onPressed: _showConfirmDemo,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppActionButton(
                text: l10n.retry,
                icon: AppIcons.notifications,
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  setState(() => _showSkeleton = !_showSkeleton);
                  SnackBarUtils.showInfo(context, l10n.loading);
                },
              ),
            ),
          ],
        ),

        if (_showSkeleton) ...[
          const SizedBox(height: AppSpacing.lg),
          const AppContentCard(
            child: SkeletonLoader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBone(width: 160, height: 18),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBone(height: 14),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBone(width: 220, height: 14),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
