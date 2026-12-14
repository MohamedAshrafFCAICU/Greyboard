import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../utils/auth_constants.dart';

/// Email request form for Forgot Password flow.
class ForgotPasswordForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final bool isSubmitting;
  final String? emailError;
  final VoidCallback onSubmit;
  final VoidCallback onHaveCode;
  final VoidCallback onBackToLogin;

  const ForgotPasswordForm({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.isSubmitting,
    this.emailError,
    required this.onSubmit,
    required this.onHaveCode,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AutofillGroup(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppHeaderBadge(icon: AppIcons.lockFill),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.forgotPasswordTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.forgotPasswordSubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: emailController,
              label: l10n.emailLabel,
              hintText: l10n.emailHint,
              enabled: !isSubmitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              prefixIcon: const Icon(AppIcons.email, size: 18),
              errorText: emailError,
              validator: (val) => AuthConstants.validateEmail(val, l10n: l10n),
              onFieldSubmitted: (_) => onSubmit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppActionButton(
              label: l10n.sendResetLinkAction,
              loadingLabel: l10n.sendingResetLink,
              height: 52.0,
              borderRadius: 14.0,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onSubmit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: isSubmitting ? null : onHaveCode,
              child: Text(l10n.haveResetCodeAction),
            ),
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: isSubmitting ? null : onBackToLogin,
              child: Text(l10n.backToLoginAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation card shown after sending a password reset email/OTP.
class ForgotPasswordSentView extends StatelessWidget {
  final String sentEmail;
  final VoidCallback onHaveCode;
  final VoidCallback onTryAnotherEmail;
  final VoidCallback onBackToLogin;

  const ForgotPasswordSentView({
    super.key,
    required this.sentEmail,
    required this.onHaveCode,
    required this.onTryAnotherEmail,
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
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.resetEmailSentBody(sentEmail),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.didntReceiveEmailPrompt,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppActionButton(label: l10n.haveResetCodeAction, onPressed: onHaveCode),
        const SizedBox(height: AppSpacing.sm),
        AppActionButton(
          label: l10n.tryAnotherEmailAction,
          variant: AppButtonVariant.outline,
          onPressed: onTryAnotherEmail,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: onBackToLogin,
          child: Text(l10n.backToLoginAction),
        ),
      ],
    );
  }
}
