import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/components/login_desktop_layout.dart';
import '../widgets/components/login_mobile_layout.dart';
import '../widgets/components/login_tablet_layout.dart';
import '../widgets/login_form.dart';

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
      }
      bloc.add(const AuthFeedbackCleared());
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

    return AuthAppShell(
      showBackButton: false,
      maxWidth: double.infinity,
      useGlassCard: false,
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
          final formContent = LoginForm(
            formKey: _formKey,
            usernameController: _usernameController,
            passwordController: _passwordController,
            passwordFocusNode: _passwordFocusNode,
            obscurePassword: _obscurePassword,
            rememberMe: _rememberMe,
            state: state,
            onToggleObscurePassword: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            onRememberMeChanged: (val) => setState(() => _rememberMe = val),
            onSubmitLogin: _submitLogin,
            onSubmitSso: _submitSso,
            onForgotPassword: () => context.push('/forgetpass'),
            onConfirmAccount: () {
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
            onSignUp: () => context.push('/signup'),
          );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => LoginMobileLayout(formContent: formContent),
            tabletLayout: (_) => LoginTabletLayout(formContent: formContent),
            desktopLayout: (_) => LoginDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.appName,
                subtitle: l10n.signInSubtitle,
              ),
              formContent: formContent,
            ),
          );
        },
      ),
    );
  }
}
