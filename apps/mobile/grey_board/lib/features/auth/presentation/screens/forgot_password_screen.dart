import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/components/auth_secondary_desktop_layout.dart';
import '../widgets/components/auth_secondary_mobile_layout.dart';
import '../widgets/components/auth_secondary_tablet_layout.dart';
import '../widgets/forgot_password_form.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthForgotPasswordRequested(email: _emailController.text.trim()),
    );
  }

  void _openResetScreen(String? email, {int cooldownSeconds = 0}) {
    context.push(
      '/reset-password',
      extra: ResetPasswordRouteArgs(
        email: email,
        initialCooldownSeconds: cooldownSeconds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AuthAppShell(
      title: l10n.forgotPasswordTitle,
      maxWidth: double.infinity,
      useGlassCard: false,
      centerOnMobile: true,
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (prev, curr) {
          if (curr.actionOrigin != AuthActionOrigin.forgotPassword) {
            return false;
          }
          final newlySent =
              curr.resetEmailSentTo != null &&
              curr.resetEmailSentTo!.isNotEmpty &&
              prev.resetEmailSentTo != curr.resetEmailSentTo;
          final newError =
              prev.actionTimestamp != curr.actionTimestamp &&
              curr.errorMessage != null &&
              curr.errorMessage!.isNotEmpty;
          return newlySent || newError;
        },
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.resetEmailSentTo != null &&
              state.resetEmailSentTo!.isNotEmpty) {
            SnackBarUtils.showSuccess(
              context,
              state.successMessage ?? l10n.checkYourEmailTitle,
            );
            _openResetScreen(state.resetEmailSentTo!, cooldownSeconds: 60);
            return;
          }
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
          }
        },
        builder: (context, state) {
          final isOrigin =
              state.actionOrigin == AuthActionOrigin.forgotPassword;
          final sentEmail = isOrigin ? state.resetEmailSentTo : null;

          final content = (sentEmail != null && sentEmail.isNotEmpty)
              ? ForgotPasswordSentView(
                  sentEmail: sentEmail,
                  onHaveCode: () =>
                      _openResetScreen(sentEmail, cooldownSeconds: 60),
                  onTryAnotherEmail: () {
                    _emailController.clear();
                    context.read<AuthBloc>().add(const AuthFeedbackCleared());
                  },
                  onBackToLogin: () => context.go('/login'),
                )
              : ForgotPasswordForm(
                  formKey: _formKey,
                  emailController: _emailController,
                  isSubmitting: state.isSubmitting && isOrigin,
                  emailError: isOrigin ? state.firstFieldError('email') : null,
                  onSubmit: _submit,
                  onHaveCode: () {
                    final typedEmail = _emailController.text.trim();
                    _openResetScreen(typedEmail.isEmpty ? null : typedEmail);
                  },
                  onBackToLogin: () => context.go('/login'),
                );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: content),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: content),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.forgotPasswordTitle,
                subtitle: l10n.forgotPasswordSubtitle,
              ),
              content: content,
            ),
          );
        },
      ),
    );
  }
}
