import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import '../widgets/swap_theme_icon.dart';

/// Minimal Admin role shell matching `apps/web`'s `AdminLayoutComponent`.
///
/// Contains only the topbar (`Greyboard Admin`, `SwapThemeIcon` Light <-> OLED,
/// Settings action, and Logout button) with zero student sidebar or
/// notification bell.
class AdminAppShell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onLogoutTap;

  const AdminAppShell({
    required this.child,
    this.onSettingsTap,
    this.onLogoutTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.cardColor,
        titleSpacing: AppSpacing.lg,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Icon(
                AppIcons.adminFill,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.adminShellTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    l10n.adminShellSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const SwapThemeIcon(),
          if (onSettingsTap != null)
            IconButton(
              icon: const Icon(AppIcons.settings, size: 20),
              tooltip: l10n.navSettings,
              onPressed: onSettingsTap,
            ),
          if (onLogoutTap != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: IconButton(
                icon: Icon(
                  AppIcons.logout,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                tooltip: l10n.logout,
                onPressed: onLogoutTap,
              ),
            ),
        ],
      ),
      body: SafeArea(top: true, bottom: false, child: child),
    );
  }
}
