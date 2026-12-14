import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import 'app_content_card.dart';

/// Shared Account Security card (Change Email + Change Password) reused by
/// `ProfileScreen` and `SettingsPlaceholderScreen`.
class AccountSecurityCard extends StatelessWidget {
  final String email;
  final VoidCallback onChangeEmailTap;
  final VoidCallback onChangePasswordTap;
  final Key? changeEmailTileKey;
  final Key? changePasswordTileKey;

  const AccountSecurityCard({
    super.key,
    required this.email,
    required this.onChangeEmailTap,
    required this.onChangePasswordTap,
    this.changeEmailTileKey,
    this.changePasswordTileKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(AppIcons.shield, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.accountSecurityTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _SecurityActionTile(
            key: changeEmailTileKey,
            icon: AppIcons.email,
            title: l10n.changeEmailTitle,
            subtitle: email.isNotEmpty
                ? '\u2066$email\u2069'
                : l10n.changeEmailSubtitle,
            subtitleMaxLines: 1,
            onTap: onChangeEmailTap,
          ),
          const Divider(height: 1),
          _SecurityActionTile(
            key: changePasswordTileKey,
            icon: AppIcons.lock,
            title: l10n.changePasswordTitle,
            subtitle: l10n.changePasswordSubtitle,
            subtitleMaxLines: 2,
            onTap: onChangePasswordTap,
          ),
        ],
      ),
    );
  }
}

class _SecurityActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int subtitleMaxLines;
  final VoidCallback onTap;

  const _SecurityActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.subtitleMaxLines,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.55 : 0.72,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: subtitleMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              AppIcons.chevronForward,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
