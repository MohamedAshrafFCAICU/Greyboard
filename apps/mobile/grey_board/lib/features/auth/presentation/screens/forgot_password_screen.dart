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
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_container.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_header_badge.dart';
import '../widgets/components/auth_secondary_layouts.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return AuthAppShell(
      title: l10n.forgotPasswordTitle,
      maxWidth: isDesktop ? 1060 : 500,
      useGlassCard: !isDesktop,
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
            context.push(
              '/reset-password',
              extra: ResetPasswordRouteArgs(
                email: state.resetEmailSentTo!,
                initialCooldownSeconds: 60,
              ),
            );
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

          final Widget content;
          if (sentEmail != null && sentEmail.isNotEmpty) {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppHeaderBadge.success(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.checkYourEmailTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.resetEmailSentBody(sentEmail),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.didntReceiveEmailPrompt,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppActionButton(
                  label: l10n.haveResetCodeAction,
                  onPressed: () => context.push(
                    '/reset-password',
                    extra: ResetPasswordRouteArgs(
                      email: sentEmail,
                      initialCooldownSeconds: 60,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppActionButton(
                  label: l10n.tryAnotherEmailAction,
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    _emailController.clear();
                    context.read<AuthBloc>().add(const AuthFeedbackCleared());
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: Text(l10n.backToLoginAction),
                ),
              ],
            );
          } else {
            content = AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AuthHeaderBadge(icon: AppIcons.lockFill),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.forgotPasswordTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.forgotPasswordSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      controller: _emailController,
                      label: l10n.emailLabel,
                      hintText: l10n.emailHint,
                      enabled: !state.isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      prefixIcon: const Icon(AppIcons.email, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('email')
                          : null,
                      validator: (val) =>
                          AuthConstants.validateEmail(val, l10n: l10n),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppActionButton(
                      label: l10n.sendResetLinkAction,
                      loadingLabel: l10n.sendingResetLink,
                      height: 52.0,
                      borderRadius: 14.0,
                      isLoading: state.isSubmitting && isOrigin,
                      onPressed: state.isSubmitting ? null : _submit,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: state.isSubmitting
                          ? null
                          : () {
                              final typedEmail = _emailController.text.trim();
                              context.push(
                                '/reset-password',
                                extra: ResetPasswordRouteArgs(
                                  email: typedEmail.isEmpty ? null : typedEmail,
                                  initialCooldownSeconds: 0,
                                ),
                              );
                            },
                      child: Text(l10n.haveResetCodeAction),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: state.isSubmitting
                          ? null
                          : () => context.go('/login'),
                      child: Text(l10n.backToLoginAction),
                    ),
                  ],
                ),
              ),
            );
          }

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: content),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: content),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.forgotPasswordTitle,
                subtitle: l10n.forgotPasswordSubtitle,
              ),
              content: GlassContainer(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}
