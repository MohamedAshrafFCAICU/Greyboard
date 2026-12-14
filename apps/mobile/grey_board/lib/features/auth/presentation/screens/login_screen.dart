import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_brand_logo.dart';
import '../../../../core/widgets/app_inline_link.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/components/login_layouts.dart';
import '../widgets/social_auth_buttons.dart';

class LoginScreen extends StatefulWidget {
  final String? infoMessage;

  const LoginScreen({this.infoMessage, super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<AuthBloc>();
      if (widget.infoMessage != null && widget.infoMessage!.trim().isNotEmpty) {
        SnackBarUtils.showInfo(context, widget.infoMessage!.trim());
      }
      if (bloc.state.actionOrigin == AuthActionOrigin.sessionRevoked) {
        final revokedMsg = _resolveBannerError(context, bloc.state);
        if (revokedMsg != null && revokedMsg.isNotEmpty) {
          SnackBarUtils.showError(context, revokedMsg);
        }
        bloc.add(const AuthFeedbackCleared());
      } else {
        bloc.add(const AuthFeedbackCleared());
      }
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _submitLogin() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    context.read<AuthBloc>().add(
      AuthLoginSubmitted(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        rememberMe: _rememberMe,
      ),
    );
  }

  void _submitSso(SocialAuthProviderType provider) {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<AuthBloc>().add(
      AuthSsoSubmitted(provider: provider, rememberMe: _rememberMe),
    );
  }

  String? _resolveBannerError(BuildContext context, AuthState state) {
    if (state.actionOrigin == AuthActionOrigin.sessionRevoked) {
      return switch (state.errorMessage) {
        'sessionCompromised' ||
        'sessionExpired' => context.l10n.sessionExpiredError,
        'accountRevoked' => context.l10n.accountLockedError,
        _ => context.l10n.sessionExpiredError,
      };
    }
    if (state.actionOrigin == AuthActionOrigin.login &&
        state.needsEmailVerification) {
      return context.l10n.emailNotConfirmedToast;
    }
    if (state.actionOrigin == AuthActionOrigin.login ||
        state.actionOrigin == AuthActionOrigin.sso) {
      return state.errorMessage;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return AuthAppShell(
      showBackButton: false,
      maxWidth: isDesktop ? 1040 : 540,
      useGlassCard: !isDesktop,
      centerOnMobile: true,
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp &&
            (curr.actionOrigin == AuthActionOrigin.sessionRevoked ||
                curr.actionOrigin == AuthActionOrigin.login ||
                curr.actionOrigin == AuthActionOrigin.sso) &&
            curr.errorMessage != null &&
            curr.errorMessage!.isNotEmpty,
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          final msg = _resolveBannerError(context, state);
          if (msg != null && msg.isNotEmpty) {
            SnackBarUtils.showError(context, msg);
          }
        },
        builder: (context, state) {
          final showVerifyPrompt =
              state.actionOrigin == AuthActionOrigin.login &&
              state.needsEmailVerification;

          final formContent = AutofillGroup(
            child: Form(
              key: _formKey,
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
                    controller: _usernameController,
                    label: l10n.usernameLabel,
                    hintText: l10n.usernameHint,
                    enabled: !state.isSubmitting,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    prefixIcon: const Icon(AppIcons.profileFill, size: 18),
                    errorText: state.firstFieldError('username'),
                    onFieldSubmitted: (_) => _passwordFocusNode.requestFocus(),
                    validator: (val) => AuthConstants.validateUsername(
                      val,
                      l10n: l10n,
                      enforceFormat: false,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    label: l10n.passwordLabel,
                    hintText: l10n.passwordHint,
                    enabled: !state.isSubmitting,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    prefixIcon: const Icon(AppIcons.lock, size: 18),
                    errorText: state.firstFieldError('password'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? AppIcons.passwordHidden
                            : AppIcons.passwordVisible,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    onFieldSubmitted: (_) => _submitLogin(),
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
                        value: _rememberMe,
                        onChanged: state.isSubmitting
                            ? null
                            : (val) =>
                                  setState(() => _rememberMe = val ?? false),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: state.isSubmitting
                              ? null
                              : () =>
                                    setState(() => _rememberMe = !_rememberMe),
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
                        onPressed: state.isSubmitting
                            ? null
                            : () => context.push('/forgetpass'),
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
                    isLoading:
                        state.isSubmitting && state.activeSsoProvider == null,
                    onPressed: state.isSubmitting ? null : _submitLogin,
                  ),
                  if (showVerifyPrompt) ...[
                    const SizedBox(height: AppSpacing.md),
                    _UnverifiedAccountTile(
                      prompt: l10n.unverifiedAccountPrompt,
                      actionLabel: l10n.confirmYourAccountAction,
                      onTap: state.isSubmitting
                          ? null
                          : () {
                              final typed = _usernameController.text.trim();
                              context.push(
                                '/confirm-email',
                                extra: ConfirmEmailRouteArgs(
                                  identifier: typed.isEmpty ? null : typed,
                                  isIdentifierEmail: typed.contains('@'),
                                  initialCooldownSeconds: 0,
                                ),
                              );
                            },
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SocialAuthButtons(
                    isDisabled: state.isSubmitting,
                    loadingProvider: state.activeSsoProvider,
                    onProviderSelected: _submitSso,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: AppInlineLink(
                      prompt: l10n.noAccountPrompt,
                      actionLabel: l10n.signUpAction,
                      onTap: state.isSubmitting
                          ? null
                          : () => context.push('/signup'),
                    ),
                  ),
                ],
              ),
            ),
          );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => LoginMobileLayout(formContent: formContent),
            tabletLayout: (_) => LoginTabletLayout(formContent: formContent),
            desktopLayout: (_) => LoginDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.appName,
                subtitle: l10n.signInSubtitle,
              ),
              formContent: GlassContainer(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: formContent,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _UnverifiedAccountTile extends StatelessWidget {
  final String prompt;
  final String actionLabel;
  final VoidCallback? onTap;

  const _UnverifiedAccountTile({
    required this.prompt,
    required this.actionLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.isOled ? AppColors.oledSurface : theme.cardColor,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Icon(
                AppIcons.email,
                size: 18,
                color: theme.colorScheme.onSurface,
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prompt,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      actionLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.chevronRight,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
