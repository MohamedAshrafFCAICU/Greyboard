import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/segmented_otp_input.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_code_extractor.dart';
import '../utils/auth_constants.dart';
import '../utils/auth_countdown_controller.dart';
import '../utils/otp_clipboard_helper.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_redirect_success_view.dart';
import '../widgets/components/auth_secondary_desktop_layout.dart';
import '../widgets/components/auth_secondary_mobile_layout.dart';
import '../widgets/components/auth_secondary_tablet_layout.dart';
import '../widgets/reset_password_form.dart';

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
  final _countdowns = AuthCountdownController();
  late final TextEditingController _emailController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _showPasswordHints = false;
  bool _hasOtpError = false;
  String _otpValue = '';

  bool get _isDeepLinkCodeMode {
    final code = widget.initialCode?.trim() ?? '';
    return code.isNotEmpty && !AuthCodeExtractor.isSixDigitOtp(code);
  }

  bool get _hasCarriedEmail =>
      (widget.initialEmail?.trim().isNotEmpty ?? false);

  String get _effectiveEmail => _hasCarriedEmail
      ? widget.initialEmail!.trim()
      : _emailController.text.trim();

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail?.trim() ?? '',
    );

    if (!_isDeepLinkCodeMode && widget.initialCooldownSeconds > 0) {
      _countdowns.startResendCooldown(widget.initialCooldownSeconds);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());

      final initial = widget.initialCode?.trim() ?? '';
      if (!_isDeepLinkCodeMode) {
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
    _countdowns.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pasteOtpFromClipboard() async {
    final extracted = await pasteSixDigitOtpFromClipboard(context);
    if (extracted == null || !mounted) return;
    setState(() {
      _hasOtpError = false;
      _otpValue = extracted;
    });
    _otpKey.currentState?.setCode(extracted, notify: true);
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

  void _goToLogin() {
    _countdowns.cancelRedirectCountdown();
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AuthAppShell(
      title: l10n.resetPasswordTitle,
      maxWidth: double.infinity,
      useGlassCard: false,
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
            _countdowns.startRedirectCountdown(
              onExpired: () {
                if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                _goToLogin();
              },
            );
            return;
          }

          if (state.actionOrigin == AuthActionOrigin.resendResetCode) {
            if (state.resendCooldownSeconds != null) {
              _countdowns.startResendCooldown(state.resendCooldownSeconds!);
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

          final Widget content = isSuccess
              ? ListenableBuilder(
                  listenable: _countdowns,
                  builder: (_, _) => AuthRedirectSuccessView(
                    title: l10n.passwordResetSuccessTitle,
                    countdownSeconds: _countdowns.redirectSeconds,
                    onContinue: _goToLogin,
                  ),
                )
              : ListenableBuilder(
                  listenable: _countdowns,
                  builder: (_, _) => ResetPasswordForm(
                    formKey: _formKey,
                    otpKey: _otpKey,
                    emailController: _emailController,
                    newPasswordController: _newPasswordController,
                    confirmPasswordController: _confirmPasswordController,
                    passwordFocusNode: _passwordFocusNode,
                    confirmPasswordFocusNode: _confirmPasswordFocusNode,
                    subtitleText: subtitleText,
                    isDeepLinkCodeMode: _isDeepLinkCodeMode,
                    hasCarriedEmail: _hasCarriedEmail,
                    isSubmitting: state.isSubmitting && isOrigin,
                    isResendingCode: state.isResendingCode,
                    isResendOrigin: isResendOrigin,
                    isLockedOut: isLockedOut,
                    hasOtpError: _hasOtpError,
                    showPasswordHints: _showPasswordHints,
                    cooldownSeconds: _countdowns.cooldownSeconds,
                    emailServerError: (isOrigin || isResendOrigin)
                        ? (state.firstFieldError('email') ??
                              state.firstFieldError('usernameOrEmail'))
                        : null,
                    newPasswordServerError: isOrigin
                        ? state.firstFieldError('newPassword')
                        : null,
                    confirmNewPasswordServerError: isOrigin
                        ? state.firstFieldError('confirmNewPassword')
                        : null,
                    onOtpChanged: (val) => setState(() {
                      _otpValue = val;
                      if (_hasOtpError) _hasOtpError = false;
                    }),
                    onPasteOtp: _pasteOtpFromClipboard,
                    onResendResetCode: _resendResetCode,
                    onSubmit: _submit,
                    onBackToLogin: _goToLogin,
                  ),
                );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: content),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: content),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.resetPasswordTitle,
                subtitle: l10n.resetPasswordSubtitle,
              ),
              content: content,
            ),
          );
        },
      ),
    );
  }
}
