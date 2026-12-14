import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Email change request form with inline server validation feedback.
class ChangeEmailForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController newEmailController;
  final bool isSubmitting;
  final String? newEmailServerError;
  final VoidCallback onSubmit;

  const ChangeEmailForm({
    super.key,
    required this.formKey,
    required this.newEmailController,
    required this.isSubmitting,
    this.newEmailServerError,
    required this.onSubmit,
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
            AppHeaderBadge(
              icon: AppIcons.email,
              iconColor: theme.colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.changeEmailTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.changeEmailDescription,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              key: const Key('change_email_input'),
              controller: newEmailController,
              label: l10n.newEmailLabel,
              hintText: l10n.emailHint,
              enabled: !isSubmitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              prefixIcon: const Icon(AppIcons.email, size: 18),
              errorText: newEmailServerError,
              validator: (v) =>
                  CountryDialConstants.validateEmail(v, l10n: l10n),
              onFieldSubmitted: (_) => onSubmit(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppActionButton(
              key: const Key('change_email_submit_button'),
              label: l10n.sendVerificationEmailAction,
              loadingLabel: l10n.sendingVerificationEmail,
              height: 52.0,
              borderRadius: 14.0,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation view displayed after sending an email-change verification link.
class ChangeEmailSentView extends StatelessWidget {
  final String pendingNewEmail;
  final VoidCallback onEnterCode;
  final VoidCallback onDone;

  const ChangeEmailSentView({
    super.key,
    required this.pendingNewEmail,
    required this.onEnterCode,
    required this.onDone,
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
          l10n.verificationEmailSentTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.verificationEmailSentBody(pendingNewEmail),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppActionButton(
          key: const Key('change_email_enter_code_button'),
          label: l10n.enterEmailChangeCodeAction,
          icon: AppIcons.key,
          height: 52.0,
          borderRadius: 14.0,
          onPressed: onEnterCode,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: onDone, child: Text(l10n.doneAction)),
      ],
    );
  }
}
