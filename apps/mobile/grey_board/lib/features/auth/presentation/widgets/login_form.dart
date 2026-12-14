import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_brand_logo.dart';
import '../../../../core/widgets/app_inline_link.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import 'social_auth_buttons.dart';
import 'unverified_account_tile.dart';

/// Credential login form, SSO providers, and unverified-account prompt.
class LoginForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final FocusNode passwordFocusNode;
  final bool obscurePassword;
  final bool rememberMe;
  final AuthState state;
  final VoidCallback onToggleObscurePassword;
  final ValueChanged<bool> onRememberMeChanged;
  final VoidCallback onSubmitLogin;
  final ValueChanged<SocialAuthProviderType> onSubmitSso;
  final VoidCallback onForgotPassword;
  final VoidCallback onConfirmAccount;
  final VoidCallback onSignUp;

  const LoginForm({
    super.key,
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
    required this.passwordFocusNode,
    required this.obscurePassword,
    required this.rememberMe,
    required this.state,
    required this.onToggleObscurePassword,
    required this.onRememberMeChanged,
    required this.onSubmitLogin,
    required this.onSubmitSso,
    required this.onForgotPassword,
    required this.onConfirmAccount,
    required this.onSignUp,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final showVerifyPrompt =
        state.actionOrigin == AuthActionOrigin.login &&
        state.needsEmailVerification;

    return AutofillGroup(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: AppBrandLogo(size: 52)),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.signInTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.signInSubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: usernameController,
              label: l10n.usernameLabel,
              hintText: l10n.usernameHint,
              enabled: !state.isSubmitting,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              prefixIcon: const Icon(AppIcons.profileFill, size: 18),
              errorText: state.firstFieldError('username'),
              onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
              validator: (val) => AuthConstants.validateUsername(
                val,
                l10n: l10n,
                enforceFormat: false,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: passwordController,
              focusNode: passwordFocusNode,
              label: l10n.passwordLabel,
              hintText: l10n.passwordHint,
              enabled: !state.isSubmitting,
              obscureText: obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              prefixIcon: const Icon(AppIcons.lock, size: 18),
              errorText: state.firstFieldError('password'),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? AppIcons.passwordHidden
                      : AppIcons.passwordVisible,
                  size: 18,
                ),
                onPressed: onToggleObscurePassword,
              ),
              onFieldSubmitted: (_) => onSubmitLogin(),
              validator: (val) => AuthConstants.validatePassword(
                val,
                l10n: l10n,
                enforcePolicy: false,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  onChanged: state.isSubmitting
                      ? null
                      : (val) => onRememberMeChanged(val ?? false),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: state.isSubmitting
                        ? null
                        : () => onRememberMeChanged(!rememberMe),
                    child: Text(
                      l10n.rememberMeLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  onPressed: state.isSubmitting ? null : onForgotPassword,
                  child: Text(l10n.forgotPasswordLink),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppActionButton(
              label: l10n.login,
              loadingLabel: l10n.signingIn,
              height: 52.0,
              borderRadius: 14.0,
              isLoading: state.isSubmitting && state.activeSsoProvider == null,
              onPressed: state.isSubmitting ? null : onSubmitLogin,
            ),
            if (showVerifyPrompt) ...[
              const SizedBox(height: AppSpacing.md),
              UnverifiedAccountTile(
                prompt: l10n.unverifiedAccountPrompt,
                actionLabel: l10n.confirmYourAccountAction,
                onTap: state.isSubmitting ? null : onConfirmAccount,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SocialAuthButtons(
              isDisabled: state.isSubmitting,
              loadingProvider: state.activeSsoProvider,
              onProviderSelected: onSubmitSso,
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: AppInlineLink(
                prompt: l10n.noAccountPrompt,
                actionLabel: l10n.signUpAction,
                onTap: state.isSubmitting ? null : onSignUp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
