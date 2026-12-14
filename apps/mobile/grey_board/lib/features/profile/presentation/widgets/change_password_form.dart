import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/password_policy_status.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/password_requirements_checklist.dart';

/// Password change form enforcing the 5-rule policy and non-reuse of the
/// current password.
class ChangePasswordForm extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController currentPasswordController;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final FocusNode currentPasswordFocus;
  final FocusNode newPasswordFocus;
  final FocusNode confirmPasswordFocus;
  final bool isSubmitting;
  final bool showPasswordHints;
  final String? currentPasswordServerError;
  final String? newPasswordServerError;
  final String? confirmNewPasswordServerError;
  final VoidCallback onSubmit;

  const ChangePasswordForm({
    super.key,
    required this.formKey,
    required this.currentPasswordController,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.currentPasswordFocus,
    required this.newPasswordFocus,
    required this.confirmPasswordFocus,
    required this.isSubmitting,
    required this.showPasswordHints,
    this.currentPasswordServerError,
    this.newPasswordServerError,
    this.confirmNewPasswordServerError,
    required this.onSubmit,
  });

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AutofillGroup(
      child: Form(
        key: widget.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppHeaderBadge(
              icon: AppIcons.lock,
              iconColor: theme.colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.changePasswordTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.changePasswordDescription,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              key: const Key('change_password_current_input'),
              controller: widget.currentPasswordController,
              focusNode: widget.currentPasswordFocus,
              label: l10n.currentPasswordLabel,
              hintText: l10n.currentPasswordHint,
              enabled: !widget.isSubmitting,
              obscureText: _obscureCurrent,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.password],
              prefixIcon: const Icon(AppIcons.lock, size: 18),
              errorText: widget.currentPasswordServerError,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureCurrent
                      ? AppIcons.passwordHidden
                      : AppIcons.passwordVisible,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
              validator: (val) => (val == null || val.isEmpty)
                  ? l10n.validationCurrentPasswordRequired
                  : null,
              onFieldSubmitted: (_) => widget.newPasswordFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('change_password_new_input'),
              controller: widget.newPasswordController,
              focusNode: widget.newPasswordFocus,
              label: l10n.newPasswordLabel,
              hintText: l10n.newPasswordHint,
              enabled: !widget.isSubmitting,
              obscureText: _obscureNew,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              prefixIcon: const Icon(AppIcons.key, size: 18),
              errorText: widget.newPasswordServerError,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNew
                      ? AppIcons.passwordHidden
                      : AppIcons.passwordVisible,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
              validator: (val) {
                final raw = val ?? '';
                if (raw.isEmpty) return l10n.validationPasswordRequired;
                if (!PasswordPolicyStatus.evaluate(raw).isValid) {
                  return l10n.validationPasswordPolicy;
                }
                if (raw == widget.currentPasswordController.text) {
                  return l10n.validationNewPasswordSameAsCurrent;
                }
                return null;
              },
              onFieldSubmitted: (_) =>
                  widget.confirmPasswordFocus.requestFocus(),
            ),
            ListenableBuilder(
              listenable: Listenable.merge([
                widget.newPasswordFocus,
                widget.newPasswordController,
              ]),
              builder: (context, _) => PasswordRequirementsChecklist(
                password: widget.newPasswordController.text,
                isExpanded:
                    widget.newPasswordFocus.hasFocus ||
                    widget.newPasswordController.text.isNotEmpty ||
                    widget.showPasswordHints ||
                    widget.newPasswordServerError != null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('change_password_confirm_input'),
              controller: widget.confirmPasswordController,
              focusNode: widget.confirmPasswordFocus,
              label: l10n.confirmNewPasswordLabel,
              hintText: l10n.confirmNewPasswordHint,
              enabled: !widget.isSubmitting,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              prefixIcon: const Icon(AppIcons.key, size: 18),
              errorText: widget.confirmNewPasswordServerError,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? AppIcons.passwordHidden
                      : AppIcons.passwordVisible,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (val) {
                final raw = val ?? '';
                if (raw.isEmpty) {
                  return l10n.validationConfirmPasswordRequired;
                }
                if (raw != widget.newPasswordController.text) {
                  return l10n.validationPasswordsMismatch;
                }
                return null;
              },
              onFieldSubmitted: (_) => widget.onSubmit(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppActionButton(
              key: const Key('change_password_submit_button'),
              label: l10n.updatePasswordAction,
              loadingLabel: l10n.updatingPassword,
              height: 52.0,
              borderRadius: 14.0,
              isLoading: widget.isSubmitting,
              onPressed: widget.isSubmitting ? null : widget.onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation card shown after successfully updating the account password.
class ChangePasswordSuccessView extends StatelessWidget {
  final String message;
  final VoidCallback onDone;

  const ChangePasswordSuccessView({
    super.key,
    required this.message,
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
          l10n.passwordResetSuccessTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppActionButton(
          label: l10n.doneAction,
          height: 52.0,
          borderRadius: 14.0,
          onPressed: onDone,
        ),
      ],
    );
  }
}
