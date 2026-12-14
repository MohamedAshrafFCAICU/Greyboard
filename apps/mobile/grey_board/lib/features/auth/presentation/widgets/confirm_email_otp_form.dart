import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/segmented_otp_input.dart';
import '../utils/auth_code_extractor.dart';
import 'otp_lockout_banner.dart';

/// 6-digit OTP email verification form with optional identifier input, paste
/// helper, lockout banner, and resend cooldown button.
class ConfirmEmailOtpForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final GlobalKey<SegmentedOtpInputState> otpKey;
  final TextEditingController identifierController;
  final String screenTitle;
  final String subtitle;
  final bool hasCarriedIdentifier;
  final bool isSubmitting;
  final bool isResendingCode;
  final bool isResendOrigin;
  final bool isLockedOut;
  final bool hasOtpError;
  final int cooldownSeconds;
  final String? identifierServerError;
  final ValueChanged<String> onOtpChanged;
  final VoidCallback onPasteOtp;
  final VoidCallback onSubmitOtp;
  final VoidCallback onResendCode;
  final VoidCallback onBackToLogin;

  const ConfirmEmailOtpForm({
    super.key,
    required this.formKey,
    required this.otpKey,
    required this.identifierController,
    required this.screenTitle,
    required this.subtitle,
    required this.hasCarriedIdentifier,
    required this.isSubmitting,
    required this.isResendingCode,
    required this.isResendOrigin,
    required this.isLockedOut,
    required this.hasOtpError,
    required this.cooldownSeconds,
    this.identifierServerError,
    required this.onOtpChanged,
    required this.onPasteOtp,
    required this.onSubmitOtp,
    required this.onResendCode,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canResend = cooldownSeconds <= 0 && !isResendingCode && !isSubmitting;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppHeaderBadge(icon: AppIcons.email),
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
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (!hasCarriedIdentifier) ...[
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: identifierController,
              label: l10n.identifierEmailOrUsernameLabel,
              hintText: l10n.identifierEmailOrUsernameHint,
              enabled: !isSubmitting && !isResendingCode,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              prefixIcon: const Icon(AppIcons.email, size: 18),
              errorText: identifierServerError,
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? l10n.validationIdentifierRequired
                  : null,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SegmentedOtpInput(
            key: otpKey,
            length: 6,
            enabled: !isSubmitting && !isResendingCode && !isLockedOut,
            hasError: hasOtpError || isLockedOut,
            autofocus: hasCarriedIdentifier,
            pasteExtractor: AuthCodeExtractor.extractSixDigitOtp,
            onChanged: onOtpChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: (isSubmitting || isResendingCode || isLockedOut)
                  ? null
                  : onPasteOtp,
              icon: const Icon(AppIcons.copy, size: 16),
              label: Text(l10n.pasteFromClipboardTooltip),
            ),
          ),
          if (isLockedOut) ...[
            const SizedBox(height: AppSpacing.xs),
            const OtpLockoutBanner(),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppActionButton(
            label: l10n.verifyCodeAction,
            loadingLabel: l10n.verifyingEmail,
            isLoading: isSubmitting,
            height: 52.0,
            borderRadius: 14.0,
            onPressed: (isSubmitting || isResendingCode || isLockedOut)
                ? null
                : onSubmitOtp,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isLockedOut)
            AppActionButton(
              label: cooldownSeconds > 0
                  ? l10n.resendCodeInSeconds(cooldownSeconds)
                  : l10n.resendCodeAction,
              loadingLabel: l10n.resendingCodeAction,
              isLoading: isResendingCode && isResendOrigin,
              variant: AppButtonVariant.outline,
              height: 52.0,
              borderRadius: 14.0,
              onPressed: canResend ? onResendCode : null,
            )
          else
            TextButton(
              onPressed: canResend ? onResendCode : null,
              child: Text(
                isResendingCode
                    ? l10n.resendingCodeAction
                    : (cooldownSeconds > 0
                          ? l10n.resendCodeInSeconds(cooldownSeconds)
                          : l10n.resendCodeAction),
              ),
            ),
          TextButton(
            onPressed: isSubmitting ? null : onBackToLogin,
            child: Text(l10n.backToLoginAction),
          ),
        ],
      ),
    );
  }
}
