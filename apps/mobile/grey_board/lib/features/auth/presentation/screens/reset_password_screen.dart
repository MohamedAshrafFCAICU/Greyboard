import 'dart:async';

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
import '../utils/auth_code_extractor.dart';
import '../utils/auth_constants.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_header_badge.dart';
import '../widgets/components/auth_secondary_layouts.dart';
import '../widgets/password_requirements_checklist.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String? initialCode;

  const ResetPasswordScreen({this.initialCode, super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showPasswordHints = false;
  Timer? _countdownTimer;
  int _countdown = 5;

  void _onPasswordFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(
      text: widget.initialCode?.trim() ?? '',
    );
    _passwordFocusNode.addListener(_onPasswordFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());
    });
  }

  @override
  void didUpdateWidget(covariant ResetPasswordScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = widget.initialCode?.trim() ?? '';
    if (nextCode.isNotEmpty && nextCode != _codeController.text.trim()) {
      _codeController.text = nextCode;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _passwordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    _confirmPasswordFocusNode.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startRedirectCountdown() {
    if (_countdownTimer != null) return;
    _countdown = 5;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _countdown--);
      if (_countdown <= 0) {
        timer.cancel();
        if (ModalRoute.of(context)?.isCurrent == true) {
          context.go('/login');
        }
      }
    });
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final extracted = AuthCodeExtractor.extract(raw);
    if (extracted.isEmpty || !mounted) return;
    _codeController.text = extracted;
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _showPasswordHints = true);
      return;
    }
    TextInput.finishAutofillContext();
    context.read<AuthBloc>().add(
      AuthResetPasswordRequested(
        code: _codeController.text.trim(),
        newPassword: _newPasswordController.text,
        confirmNewPassword: _confirmPasswordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return AuthAppShell(
      title: l10n.resetPasswordTitle,
      maxWidth: isDesktop ? 1060 : 500,
      useGlassCard: !isDesktop,
      centerOnMobile: true,
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            curr.actionOrigin == AuthActionOrigin.resetPassword &&
            ((curr.passwordResetSuccess && !prev.passwordResetSuccess) ||
                (prev.actionTimestamp != curr.actionTimestamp &&
                    curr.errorMessage != null &&
                    curr.errorMessage!.isNotEmpty)),
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.passwordResetSuccess) {
            _startRedirectCountdown();
            return;
          }
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
          }
        },
        builder: (context, state) {
          final isOrigin = state.actionOrigin == AuthActionOrigin.resetPassword;
          final isSuccess = isOrigin && state.passwordResetSuccess;

          final Widget content;
          if (isSuccess) {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const AuthHeaderBadge(
                  icon: AppIcons.checkmarkCircle,
                  iconColor: AppColors.success,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.passwordResetSuccessTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.redirectingToLoginIn(_countdown.clamp(0, 5)),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppActionButton(
                  label: l10n.backToLoginAction,
                  onPressed: () {
                    _countdownTimer?.cancel();
                    context.go('/login');
                  },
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
                    const AuthHeaderBadge(icon: AppIcons.key),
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
                      l10n.resetPasswordSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      controller: _codeController,
                      label: l10n.verificationCodeLabel,
                      hintText: l10n.verificationCodeHint,
                      textStyle: AppTypography.tabularFigures(
                        base: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                        ),
                      ),
                      enabled: !state.isSubmitting,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(AppIcons.key, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('code')
                          : null,
                      suffixIcon: IconButton(
                        icon: const Icon(AppIcons.copy, size: 18),
                        tooltip: l10n.pasteFromClipboardTooltip,
                        onPressed: state.isSubmitting ? null : _pasteCode,
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? l10n.validationCodeRequired
                          : null,
                      onFieldSubmitted: (_) =>
                          _passwordFocusNode.requestFocus(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _newPasswordController,
                      focusNode: _passwordFocusNode,
                      label: l10n.newPasswordLabel,
                      hintText: l10n.newPasswordHint,
                      enabled: !state.isSubmitting,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      prefixIcon: const Icon(AppIcons.lock, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('newPassword')
                          : null,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) =>
                          _confirmPasswordFocusNode.requestFocus(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? AppIcons.passwordHidden
                              : AppIcons.passwordVisible,
                          size: 18,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (v) =>
                          AuthConstants.validatePassword(v, l10n: l10n),
                    ),
                    PasswordRequirementsChecklist(
                      password: _newPasswordController.text,
                      isExpanded:
                          _passwordFocusNode.hasFocus ||
                          _newPasswordController.text.isNotEmpty ||
                          _showPasswordHints ||
                          (isOrigin &&
                              state.firstFieldError('newPassword') != null),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _confirmPasswordController,
                      focusNode: _confirmPasswordFocusNode,
                      label: l10n.confirmNewPasswordLabel,
                      hintText: l10n.confirmNewPasswordHint,
                      enabled: !state.isSubmitting,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      prefixIcon: const Icon(AppIcons.lock, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('confirmNewPassword')
                          : null,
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
                      validator: (v) => AuthConstants.validateConfirmPassword(
                        v,
                        password: _newPasswordController.text,
                        l10n: l10n,
                      ),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppActionButton(
                      label: l10n.resetPasswordAction,
                      loadingLabel: l10n.resettingPassword,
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
                title: l10n.resetPasswordTitle,
                subtitle: l10n.resetPasswordSubtitle,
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
