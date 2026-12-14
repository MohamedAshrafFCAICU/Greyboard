import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/password_requirements_checklist.dart';
import '../utils/auth_constants.dart';

/// Reusable password + 5-rule [PasswordRequirementsChecklist] + confirm
/// password field group used across registration, profile completion, and
/// password reset screens.
class PasswordConfirmationFields extends StatefulWidget {
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocusNode;
  final String passwordLabel;
  final String passwordHint;
  final String confirmLabel;
  final String confirmHint;
  final bool enabled;
  final bool showHints;
  final bool sideBySide;
  final String? passwordError;
  final String? confirmError;
  final VoidCallback? onSubmitted;

  const PasswordConfirmationFields({
    super.key,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.passwordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.passwordLabel,
    required this.passwordHint,
    required this.confirmLabel,
    required this.confirmHint,
    this.enabled = true,
    this.showHints = false,
    this.sideBySide = false,
    this.passwordError,
    this.confirmError,
    this.onSubmitted,
  });

  @override
  State<PasswordConfirmationFields> createState() =>
      _PasswordConfirmationFieldsState();
}

class _PasswordConfirmationFieldsState
    extends State<PasswordConfirmationFields> {
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final passwordField = AppTextField(
      controller: widget.passwordController,
      focusNode: widget.passwordFocusNode,
      label: widget.passwordLabel,
      hintText: widget.passwordHint,
      enabled: widget.enabled,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.newPassword],
      prefixIcon: const Icon(AppIcons.lock, size: 18),
      errorText: widget.passwordError,
      onFieldSubmitted: (_) => widget.confirmPasswordFocusNode.requestFocus(),
      suffixIcon: IconButton(
        icon: Icon(
          _obscurePassword ? AppIcons.passwordHidden : AppIcons.passwordVisible,
          size: 18,
        ),
        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
      ),
      validator: (v) => AuthConstants.validatePassword(v, l10n: l10n),
    );

    final confirmField = AppTextField(
      controller: widget.confirmPasswordController,
      focusNode: widget.confirmPasswordFocusNode,
      label: widget.confirmLabel,
      hintText: widget.confirmHint,
      enabled: widget.enabled,
      obscureText: _obscureConfirm,
      textInputAction: widget.onSubmitted != null
          ? TextInputAction.done
          : TextInputAction.next,
      autofillHints: const [AutofillHints.newPassword],
      prefixIcon: const Icon(AppIcons.lock, size: 18),
      errorText: widget.confirmError,
      onFieldSubmitted: widget.onSubmitted != null
          ? (_) => widget.onSubmitted!()
          : null,
      suffixIcon: IconButton(
        icon: Icon(
          _obscureConfirm ? AppIcons.passwordHidden : AppIcons.passwordVisible,
          size: 18,
        ),
        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
      ),
      validator: (v) => AuthConstants.validateConfirmPassword(
        v,
        password: widget.passwordController.text,
        l10n: l10n,
      ),
    );

    final checklist = ListenableBuilder(
      listenable: Listenable.merge([
        widget.passwordFocusNode,
        widget.passwordController,
      ]),
      builder: (context, _) => PasswordRequirementsChecklist(
        password: widget.passwordController.text,
        isExpanded:
            widget.passwordFocusNode.hasFocus ||
            widget.passwordController.text.isNotEmpty ||
            widget.showHints ||
            widget.passwordError != null,
      ),
    );

    if (widget.sideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppResponsiveFieldPair(
            sideBySide: true,
            first: passwordField,
            second: confirmField,
          ),
          checklist,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        passwordField,
        checklist,
        const SizedBox(height: AppSpacing.md),
        confirmField,
      ],
    );
  }
}
