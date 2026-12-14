import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Strictly GUID-only confirmation form used for email-change confirmation and
/// GUID deep-link retry.
class ConfirmEmailGuidForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController codeController;
  final String screenTitle;
  final bool isEmailChange;
  final bool isSubmitting;
  final String? codeServerError;
  final VoidCallback onPasteGuid;
  final VoidCallback onSubmit;
  final VoidCallback onBackToLogin;

  const ConfirmEmailGuidForm({
    super.key,
    required this.formKey,
    required this.codeController,
    required this.screenTitle,
    required this.isEmailChange,
    required this.isSubmitting,
    this.codeServerError,
    required this.onPasteGuid,
    required this.onSubmit,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppHeaderBadge(icon: isEmailChange ? AppIcons.email : AppIcons.key),
          const SizedBox(height: AppSpacing.md),
          Text(
            screenTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.pasteCodeInstruction,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: codeController,
            label: l10n.verificationCodeLabel,
            hintText: l10n.verificationCodeHint,
            enabled: !isSubmitting,
            textStyle: AppTypography.tabularFigures(
              base: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
            prefixIcon: const Icon(AppIcons.key, size: 18),
            errorText: codeServerError,
            suffixIcon: IconButton(
              icon: const Icon(AppIcons.copy, size: 18),
              tooltip: l10n.pasteFromClipboardTooltip,
              onPressed: isSubmitting ? null : onPasteGuid,
            ),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? l10n.validationCodeRequired
                : null,
            onFieldSubmitted: (_) {
              if (!isSubmitting) onSubmit();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppActionButton(
            label: l10n.verifyCodeAction,
            loadingLabel: l10n.verifyingEmail,
            isLoading: isSubmitting,
            height: 52.0,
            borderRadius: 14.0,
            onPressed: isSubmitting ? null : onSubmit,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: isSubmitting ? null : onBackToLogin,
            child: Text(l10n.backToLoginAction),
          ),
        ],
      ),
    );
  }
}
