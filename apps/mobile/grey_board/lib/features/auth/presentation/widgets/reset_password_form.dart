import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/segmented_otp_input.dart';
import '../utils/auth_code_extractor.dart';
import '../utils/auth_constants.dart';
import 'otp_lockout_banner.dart';
import 'password_confirmation_fields.dart';

/// Password-reset form supporting both 6-digit OTP + resend and GUID deep-link
/// verification modes.
class ResetPasswordForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final GlobalKey<SegmentedOtpInputState> otpKey;
  final TextEditingController emailController;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocusNode;
  final String subtitleText;
  final bool isDeepLinkCodeMode;
  final bool hasCarriedEmail;
  final bool isSubmitting;
  final bool isResendingCode;
  final bool isResendOrigin;
  final bool isLockedOut;
  final bool hasOtpError;
  final bool showPasswordHints;
  final int cooldownSeconds;
  final String? emailServerError;
  final String? newPasswordServerError;
  final String? confirmNewPasswordServerError;
  final ValueChanged<String> onOtpChanged;
  final VoidCallback onPasteOtp;
  final VoidCallback onResendResetCode;
  final VoidCallback onSubmit;
  final VoidCallback onBackToLogin;

  const ResetPasswordForm({
    super.key,
    required this.formKey,
    required this.otpKey,
    required this.emailController,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.passwordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.subtitleText,
    required this.isDeepLinkCodeMode,
    required this.hasCarriedEmail,
    required this.isSubmitting,
    required this.isResendingCode,
    required this.isResendOrigin,
    required this.isLockedOut,
    required this.hasOtpError,
    required this.showPasswordHints,
    required this.cooldownSeconds,
    this.emailServerError,
    this.newPasswordServerError,
    this.confirmNewPasswordServerError,
    required this.onOtpChanged,
    required this.onPasteOtp,
    required this.onResendResetCode,
    required this.onSubmit,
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
            const AppHeaderBadge(icon: AppIcons.key),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.resetPasswordTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitleText,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (isDeepLinkCodeMode) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      AppIcons.verified,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.verificationLinkReadyBanner,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ] else ...[
              if (!hasCarriedEmail) ...[
                AppTextField(
                  controller: emailController,
                  label: l10n.emailLabel,
                  hintText: l10n.emailHint,
                  enabled: !isSubmitting && !isResendingCode,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  prefixIcon: const Icon(AppIcons.email, size: 18),
                  errorText: emailServerError,
                  validator: (val) =>
                      AuthConstants.validateEmail(val, l10n: l10n),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SegmentedOtpInput(
                key: otpKey,
                length: 6,
                enabled: !isSubmitting && !isResendingCode && !isLockedOut,
                hasError: hasOtpError || isLockedOut,
                autofocus: hasCarriedEmail,
                pasteExtractor: AuthCodeExtractor.extractSixDigitOtp,
                onChanged: onOtpChanged,
                onCompleted: (_) => passwordFocusNode.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed:
                        (cooldownSeconds > 0 || isResendingCode || isSubmitting)
                        ? null
                        : onResendResetCode,
                    child: Text(
                      isResendingCode
                          ? l10n.resendingCodeAction
                          : (cooldownSeconds > 0
                                ? l10n.resendCodeInSeconds(cooldownSeconds)
                                : l10n.resendCodeAction),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: (isSubmitting || isResendingCode || isLockedOut)
                        ? null
                        : onPasteOtp,
                    icon: const Icon(AppIcons.copy, size: 16),
                    label: Text(l10n.pasteFromClipboardTooltip),
                  ),
                ],
              ),
              if (isLockedOut) ...[
                const SizedBox(height: AppSpacing.xs),
                const OtpLockoutBanner(),
              ],
              const SizedBox(height: AppSpacing.md),
            ],
            PasswordConfirmationFields(
              passwordController: newPasswordController,
              confirmPasswordController: confirmPasswordController,
              passwordFocusNode: passwordFocusNode,
              confirmPasswordFocusNode: confirmPasswordFocusNode,
              passwordLabel: l10n.newPasswordLabel,
              passwordHint: l10n.newPasswordHint,
              confirmLabel: l10n.confirmNewPasswordLabel,
              confirmHint: l10n.confirmNewPasswordHint,
              enabled: !isSubmitting && !isLockedOut,
              showHints: showPasswordHints,
              passwordError: newPasswordServerError,
              confirmError: confirmNewPasswordServerError,
              onSubmitted: isLockedOut ? null : onSubmit,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (isLockedOut)
              AppActionButton(
                label: cooldownSeconds > 0
                    ? l10n.resendCodeInSeconds(cooldownSeconds)
                    : l10n.resendCodeAction,
                loadingLabel: l10n.resendingCodeAction,
                isLoading: isResendingCode && isResendOrigin,
                height: 52.0,
                borderRadius: 14.0,
                onPressed: (cooldownSeconds > 0 || isResendingCode)
                    ? null
                    : onResendResetCode,
              )
            else
              AppActionButton(
                label: l10n.resetPasswordAction,
                loadingLabel: l10n.resettingPassword,
                height: 52.0,
                borderRadius: 14.0,
                isLoading: isSubmitting,
                onPressed: isSubmitting ? null : onSubmit,
              ),
            const SizedBox(height: AppSpacing.sm),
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
