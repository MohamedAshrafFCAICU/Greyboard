import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import 'password_confirmation_fields.dart';

/// Step 1 of registration: name, username, email, and policy-checked password.
class SignupStep1Form extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController usernameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final FocusNode firstNameFocus;
  final FocusNode lastNameFocus;
  final FocusNode usernameFocus;
  final FocusNode emailFocus;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocus;
  final AuthState state;
  final bool isOrigin;
  final bool showPasswordHints;
  final VoidCallback onContinue;

  const SignupStep1Form({
    super.key,
    required this.formKey,
    required this.firstNameController,
    required this.lastNameController,
    required this.usernameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.firstNameFocus,
    required this.lastNameFocus,
    required this.usernameFocus,
    required this.emailFocus,
    required this.passwordFocusNode,
    required this.confirmPasswordFocus,
    required this.state,
    required this.isOrigin,
    required this.showPasswordHints,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPairNames = constraints.maxWidth >= 320;
        final isWideFields = constraints.maxWidth >= 520;

        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppResponsiveFieldPair(
                sideBySide: isPairNames,
                first: AppTextField(
                  controller: firstNameController,
                  focusNode: firstNameFocus,
                  label: l10n.firstNameLabel,
                  hintText: l10n.firstNameHint,
                  enabled: !state.isSubmitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.givenName],
                  errorText: isOrigin
                      ? state.firstFieldError('firstName')
                      : null,
                  onFieldSubmitted: (_) => lastNameFocus.requestFocus(),
                  validator: (v) => AuthConstants.validateName(
                    v,
                    isFirstName: true,
                    l10n: l10n,
                  ),
                ),
                second: AppTextField(
                  controller: lastNameController,
                  focusNode: lastNameFocus,
                  label: l10n.lastNameLabel,
                  hintText: l10n.lastNameHint,
                  enabled: !state.isSubmitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.familyName],
                  errorText: isOrigin
                      ? state.firstFieldError('lastName')
                      : null,
                  onFieldSubmitted: (_) => usernameFocus.requestFocus(),
                  validator: (v) => AuthConstants.validateName(
                    v,
                    isFirstName: false,
                    l10n: l10n,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppResponsiveFieldPair(
                sideBySide: isWideFields,
                first: AppTextField(
                  controller: usernameController,
                  focusNode: usernameFocus,
                  label: l10n.usernameLabel,
                  hintText: l10n.usernameHint,
                  enabled: !state.isSubmitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newUsername],
                  prefixIcon: const Icon(AppIcons.profileFill, size: 18),
                  errorText: isOrigin
                      ? state.firstFieldError('username')
                      : null,
                  onFieldSubmitted: (_) => emailFocus.requestFocus(),
                  validator: (v) =>
                      AuthConstants.validateUsername(v, l10n: l10n),
                ),
                second: AppTextField(
                  controller: emailController,
                  focusNode: emailFocus,
                  label: l10n.emailLabel,
                  hintText: l10n.emailHint,
                  enabled: !state.isSubmitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  prefixIcon: const Icon(AppIcons.email, size: 18),
                  errorText: isOrigin ? state.firstFieldError('email') : null,
                  onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
                  validator: (v) => AuthConstants.validateEmail(v, l10n: l10n),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordConfirmationFields(
                passwordController: passwordController,
                confirmPasswordController: confirmPasswordController,
                passwordFocusNode: passwordFocusNode,
                confirmPasswordFocusNode: confirmPasswordFocus,
                passwordLabel: l10n.passwordLabel,
                passwordHint: l10n.passwordHint,
                confirmLabel: l10n.confirmPasswordLabel,
                confirmHint: l10n.confirmPasswordHint,
                enabled: !state.isSubmitting,
                showHints: showPasswordHints,
                sideBySide: isWideFields,
                passwordError: isOrigin
                    ? state.firstFieldError('password')
                    : null,
                confirmError: isOrigin
                    ? state.firstFieldError('confirmPassword')
                    : null,
                onSubmitted: onContinue,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppActionButton(
                label: l10n.continueAction,
                height: 52.0,
                borderRadius: 14.0,
                onPressed: state.isSubmitting ? null : onContinue,
              ),
            ],
          ),
        );
      },
    );
  }
}
