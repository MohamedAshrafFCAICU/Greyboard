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
import '../../../../core/widgets/segmented_otp_input.dart';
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
  final String? initialEmail;
  final int initialCooldownSeconds;

  const ResetPasswordScreen({
    this.initialCode,
    this.initialEmail,
    this.initialCooldownSeconds = 0,
    super.key,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpKey = GlobalKey<SegmentedOtpInputState>();
  late final TextEditingController _emailController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showPasswordHints = false;
  bool _hasOtpError = false;
  String _otpValue = '';
  Timer? _countdownTimer;
  Timer? _cooldownTimer;
  int _countdown = 5;
  int _cooldownSeconds = 0;

  bool get _isDeepLinkCodeMode {
    final code = widget.initialCode?.trim() ?? '';
    return code.isNotEmpty && !AuthCodeExtractor.isSixDigitOtp(code);
  }

  bool get _hasCarriedEmail =>
      (widget.initialEmail?.trim().isNotEmpty ?? false);

  String get _effectiveEmail => _hasCarriedEmail
      ? widget.initialEmail!.trim()
      : _emailController.text.trim();

  void _onPasswordFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail?.trim() ?? '',
    );
    _passwordFocusNode.addListener(_onPasswordFocusChanged);

    if (!_isDeepLinkCodeMode && widget.initialCooldownSeconds > 0) {
      _startResendCooldown(widget.initialCooldownSeconds);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());

      final initial = widget.initialCode?.trim() ?? '';
      if (!_isDeepLinkCodeMode && AuthCodeExtractor.isSixDigitOtp(initial)) {
        final otp = AuthCodeExtractor.extractSixDigitOtp(initial);
        if (otp != null) {
          _otpValue = otp;
          _otpKey.currentState?.setCode(otp, notify: false);
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant ResetPasswordScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = widget.initialCode?.trim() ?? '';
    if (nextCode.isNotEmpty &&
        nextCode != oldWidget.initialCode?.trim() &&
        AuthCodeExtractor.isSixDigitOtp(nextCode)) {
      final otp = AuthCodeExtractor.extractSixDigitOtp(nextCode);
      if (otp != null) {
        _otpValue = otp;
        _otpKey.currentState?.setCode(otp, notify: false);
      }
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _cooldownTimer?.cancel();
    _passwordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    _confirmPasswordFocusNode.dispose();
    _emailController.dispose();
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

  void _startResendCooldown(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      if (mounted) setState(() => _cooldownSeconds = 0);
      return;
    }
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _pasteOtpFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final extracted = AuthCodeExtractor.extractSixDigitOtp(raw);
    if (!mounted) return;
    if (extracted == null) {
      SnackBarUtils.showWarning(
        context,
        context.l10n.otpNoCodeInClipboardToast,
      );
      return;
    }
    setState(() {
      _hasOtpError = false;
      _otpValue = extracted;
    });
    _otpKey.currentState?.setCode(extracted, notify: true);
    SnackBarUtils.showInfo(context, context.l10n.otpPasteSuccessToast);
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();

    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) {
      setState(() => _showPasswordHints = true);
    }

    if (_isDeepLinkCodeMode) {
      if (!formValid) return;
      TextInput.finishAutofillContext();
      context.read<AuthBloc>().add(
        AuthResetPasswordRequested(
          code: widget.initialCode!.trim(),
          newPassword: _newPasswordController.text,
          confirmNewPassword: _confirmPasswordController.text,
        ),
      );
      return;
    }

    final otpCode = _otpKey.currentState?.code ?? _otpValue;
    if (!AuthCodeExtractor.isSixDigitOtp(otpCode)) {
      setState(() => _hasOtpError = true);
      _otpKey.currentState?.triggerErrorShake();
      SnackBarUtils.showWarning(
        context,
        context.l10n.validationSixDigitOtpRequired,
      );
      return;
    }

    if (!formValid) return;

    final email = _effectiveEmail;
    final useEmailField = email.contains('@');
    TextInput.finishAutofillContext();
    context.read<AuthBloc>().add(
      AuthResetPasswordRequested(
        code: otpCode,
        email: useEmailField ? email : null,
        usernameOrEmail: useEmailField ? null : email,
        newPassword: _newPasswordController.text,
        confirmNewPassword: _confirmPasswordController.text,
      ),
    );
  }

  void _resendResetCode() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();

    final email = _effectiveEmail;
    final emailErr = AuthConstants.validateEmail(email, l10n: context.l10n);
    if (emailErr != null) {
      SnackBarUtils.showWarning(context, emailErr);
      return;
    }

    context.read<AuthBloc>().add(AuthResendResetCodeRequested(email: email));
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
        listenWhen: (prev, curr) {
          final isRelevant =
              curr.actionOrigin == AuthActionOrigin.resetPassword ||
              curr.actionOrigin == AuthActionOrigin.resendResetCode;
          if (!isRelevant) return false;
          return (curr.passwordResetSuccess && !prev.passwordResetSuccess) ||
              (prev.actionTimestamp != curr.actionTimestamp &&
                  curr.actionTimestamp != null);
        },
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.passwordResetSuccess) {
            _startRedirectCountdown();
            return;
          }

          if (state.actionOrigin == AuthActionOrigin.resendResetCode) {
            if (state.resendCooldownSeconds != null) {
              _startResendCooldown(state.resendCooldownSeconds!);
            }
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              SnackBarUtils.showError(context, state.errorMessage!);
            } else {
              setState(() {
                _hasOtpError = false;
                _otpValue = '';
              });
              _otpKey.currentState?.clear(requestFocus: true);
              SnackBarUtils.showSuccess(
                context,
                state.successMessage ?? l10n.resendCodeSuccessToast,
              );
            }
            return;
          }

          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
            if (!_isDeepLinkCodeMode) {
              setState(() {
                _hasOtpError = true;
                if (state.otpAttemptsLockedOut) {
                  _otpValue = '';
                }
              });
              if (state.otpAttemptsLockedOut) {
                _otpKey.currentState?.clear(requestFocus: false);
              } else {
                _otpKey.currentState?.triggerErrorShake();
              }
            }
          }
        },
        builder: (context, state) {
          final isOrigin = state.actionOrigin == AuthActionOrigin.resetPassword;
          final isResendOrigin =
              state.actionOrigin == AuthActionOrigin.resendResetCode;
          final isSuccess = isOrigin && state.passwordResetSuccess;
          final isLockedOut =
              !_isDeepLinkCodeMode && state.otpAttemptsLockedOut;

          final subtitleText = _isDeepLinkCodeMode
              ? l10n.resetPasswordSubtitle
              : (_hasCarriedEmail
                    ? l10n.otpResetSentToInstruction(
                        widget.initialEmail!.trim(),
                      )
                    : l10n.otpResetInstruction);

          final Widget content;
          if (isSuccess) {
            content = Column(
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
                      subtitleText,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_isDeepLinkCodeMode) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.25,
                            ),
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
                      if (!_hasCarriedEmail) ...[
                        AppTextField(
                          controller: _emailController,
                          label: l10n.emailLabel,
                          hintText: l10n.emailHint,
                          enabled:
                              !state.isSubmitting && !state.isResendingCode,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          prefixIcon: const Icon(AppIcons.email, size: 18),
                          errorText: (isOrigin || isResendOrigin)
                              ? (state.firstFieldError('email') ??
                                    state.firstFieldError('usernameOrEmail'))
                              : null,
                          validator: (val) =>
                              AuthConstants.validateEmail(val, l10n: l10n),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      SegmentedOtpInput(
                        key: _otpKey,
                        length: 6,
                        enabled:
                            !state.isSubmitting &&
                            !state.isResendingCode &&
                            !isLockedOut,
                        hasError: _hasOtpError || isLockedOut,
                        autofocus: _hasCarriedEmail,
                        pasteExtractor: AuthCodeExtractor.extractSixDigitOtp,
                        onChanged: (val) {
                          setState(() {
                            _otpValue = val;
                            if (_hasOtpError) _hasOtpError = false;
                          });
                        },
                        // Move focus cleanly to New Password without submitting.
                        onCompleted: (_) => _passwordFocusNode.requestFocus(),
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
                                (_cooldownSeconds > 0 ||
                                    state.isResendingCode ||
                                    state.isSubmitting)
                                ? null
                                : _resendResetCode,
                            child: Text(
                              state.isResendingCode
                                  ? l10n.resendingCodeAction
                                  : (_cooldownSeconds > 0
                                        ? l10n.resendCodeInSeconds(
                                            _cooldownSeconds,
                                          )
                                        : l10n.resendCodeAction),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed:
                                (state.isSubmitting ||
                                    state.isResendingCode ||
                                    isLockedOut)
                                ? null
                                : _pasteOtpFromClipboard,
                            icon: const Icon(AppIcons.copy, size: 16),
                            label: Text(l10n.pasteFromClipboardTooltip),
                          ),
                        ],
                      ),
                      if (isLockedOut) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer.withValues(
                              alpha: 0.45,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.error.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.statusWarning,
                                size: 18,
                                color: theme.colorScheme.error,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.otpLockoutNotice,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppTextField(
                      controller: _newPasswordController,
                      focusNode: _passwordFocusNode,
                      label: l10n.newPasswordLabel,
                      hintText: l10n.newPasswordHint,
                      enabled: !state.isSubmitting && !isLockedOut,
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
                      enabled: !state.isSubmitting && !isLockedOut,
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
                      onFieldSubmitted: (_) => isLockedOut ? null : _submit(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (isLockedOut)
                      AppActionButton(
                        label: _cooldownSeconds > 0
                            ? l10n.resendCodeInSeconds(_cooldownSeconds)
                            : l10n.resendCodeAction,
                        loadingLabel: l10n.resendingCodeAction,
                        isLoading: state.isResendingCode && isResendOrigin,
                        height: 52.0,
                        borderRadius: 14.0,
                        onPressed:
                            (_cooldownSeconds > 0 || state.isResendingCode)
                            ? null
                            : _resendResetCode,
                      )
                    else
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
