import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';

/// Shared post-confirmation / post-reset success view with solid green hero
/// badge, redirect countdown text, and immediate CTA.
class AuthRedirectSuccessView extends StatelessWidget {
  final String title;
  final String? message;
  final int countdownSeconds;
  final VoidCallback onContinue;

  const AuthRedirectSuccessView({
    super.key,
    required this.title,
    this.message,
    required this.countdownSeconds,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppHeaderBadge.success(),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (message != null && message!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.redirectingToLoginIn(countdownSeconds.clamp(0, 5)),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppActionButton(label: l10n.backToLoginAction, onPressed: onContinue),
      ],
    );
  }
}
