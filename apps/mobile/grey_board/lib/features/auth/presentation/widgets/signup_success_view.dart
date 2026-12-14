import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';

/// Post-registration confirmation view directing the user to enter their OTP
/// verification code or return to sign in.
class SignupSuccessView extends StatelessWidget {
  final String registeredEmail;
  final VoidCallback onEnterCode;
  final VoidCallback onBackToLogin;

  const SignupSuccessView({
    super.key,
    required this.registeredEmail,
    required this.onEnterCode,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppHeaderBadge.success(),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.checkYourEmailTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.registrationSuccessBody(registeredEmail),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppActionButton(
          label: l10n.enterConfirmationCodeAction,
          height: 52.0,
          borderRadius: 14.0,
          onPressed: onEnterCode,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppActionButton(
          label: l10n.backToLoginAction,
          variant: AppButtonVariant.outline,
          height: 52.0,
          borderRadius: 14.0,
          onPressed: onBackToLogin,
        ),
      ],
    );
  }
}
