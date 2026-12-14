import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_loading_status_view.dart';
import '../../../../core/widgets/segmented_otp_input.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_code_extractor.dart';
import '../utils/auth_countdown_controller.dart';
import '../utils/otp_clipboard_helper.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_redirect_success_view.dart';
import '../widgets/components/auth_secondary_desktop_layout.dart';
import '../widgets/components/auth_secondary_mobile_layout.dart';
import '../widgets/components/auth_secondary_tablet_layout.dart';
import '../widgets/confirm_email_guid_form.dart';
import '../widgets/confirm_email_otp_form.dart';

enum ConfirmEmailMode { registration, emailChange }

class ConfirmEmailScreen extends StatefulWidget {
  final String? initialCode;
  final String? initialIdentifier;
  final bool isIdentifierEmail;
  final int initialCooldownSeconds;
  final ConfirmEmailMode mode;

  const ConfirmEmailScreen({
    this.initialCode,
    this.initialIdentifier,
    this.isIdentifierEmail = true,
    this.initialCooldownSeconds = 0,
    this.mode = ConfirmEmailMode.registration,
    super.key,
  });

  @override
  State<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends State<ConfirmEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpKey = GlobalKey<SegmentedOtpInputState>();
  final _countdowns = AuthCountdownController();
  late final TextEditingController _codeController;
  late final TextEditingController _identifierController;

  String _otpValue = '';
  bool _hasOtpError = false;
  bool _autoSubmitted = false;
  bool _isAutoDeepLinkInFlight = false;

  bool get _isEmailChange => widget.mode == ConfirmEmailMode.emailChange;
  bool get _isGuidDeepLink =>
      !_isEmailChange && AuthCodeExtractor.isGuid(widget.initialCode);
  bool get _hasCarriedIdentifier =>
      (widget.initialIdentifier?.trim().isNotEmpty ?? false);

  String get _effectiveIdentifier => _hasCarriedIdentifier
      ? widget.initialIdentifier!.trim()
      : _identifierController.text.trim();

  AuthActionOrigin get _expectedOrigin => _isEmailChange
      ? AuthActionOrigin.confirmEmailChange
      : AuthActionOrigin.confirmEmail;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCode?.trim() ?? '';
    _codeController = TextEditingController(text: initial);
    _identifierController = TextEditingController(
      text: widget.initialIdentifier?.trim() ?? '',
    );

    if (!_isEmailChange && widget.initialCooldownSeconds > 0) {
      _countdowns.startResendCooldown(widget.initialCooldownSeconds);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());

      if (_isEmailChange) {
        if (initial.isNotEmpty && !_autoSubmitted) {
          _autoSubmitted = true;
          setState(() => _isAutoDeepLinkInFlight = true);
          context.read<AuthBloc>().add(
            AuthConfirmEmailRequested(code: initial, isEmailChange: true),
          );
        }
        return;
      }

      if (_isGuidDeepLink && !_autoSubmitted) {
        _autoSubmitted = true;
        setState(() => _isAutoDeepLinkInFlight = true);
        context.read<AuthBloc>().add(
          AuthConfirmEmailRequested(code: initial, isEmailChange: false),
        );
        return;
      }

      final otp = AuthCodeExtractor.extractSixDigitOtp(initial);
      if (otp != null) {
        _otpValue = otp;
        _otpKey.currentState?.setCode(otp, notify: false);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ConfirmEmailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = widget.initialCode?.trim() ?? '';
    if (nextCode.isEmpty || nextCode == oldWidget.initialCode?.trim()) {
      return;
    }

    if (_isEmailChange || AuthCodeExtractor.isGuid(nextCode)) {
      _codeController.text = nextCode;
      setState(() => _isAutoDeepLinkInFlight = true);
      context.read<AuthBloc>().add(
        AuthConfirmEmailRequested(
          code: nextCode,
          isEmailChange: _isEmailChange,
        ),
      );
      return;
    }

    final otp = AuthCodeExtractor.extractSixDigitOtp(nextCode);
    if (otp != null) {
      setState(() {
        _hasOtpError = false;
        _otpValue = otp;
      });
      _otpKey.currentState?.setCode(otp, notify: false);
    }
  }

  @override
  void dispose() {
    _countdowns.dispose();
    _codeController.dispose();
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _pasteGuidFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final extracted = AuthCodeExtractor.extract(data?.text ?? '');
    if (extracted.isEmpty || !mounted) return;
    _codeController.text = extracted;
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

  void _submitGuid() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthConfirmEmailRequested(
        code: _codeController.text.trim(),
        isEmailChange: _isEmailChange,
      ),
    );
  }

  void _submitOtpManual() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_hasCarriedIdentifier &&
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final currentCode = _otpKey.currentState?.code ?? _otpValue;
    if (!AuthCodeExtractor.isSixDigitOtp(currentCode)) {
      setState(() => _hasOtpError = true);
      _otpKey.currentState?.triggerErrorShake();
      SnackBarUtils.showWarning(
        context,
        context.l10n.validationSixDigitOtpRequired,
      );
      return;
    }

    final identifier = _effectiveIdentifier;
    final useEmailField = widget.isIdentifierEmail || identifier.contains('@');
    context.read<AuthBloc>().add(
      AuthConfirmEmailRequested(
        code: currentCode,
        email: useEmailField ? identifier : null,
        usernameOrEmail: useEmailField ? null : identifier,
        isEmailChange: false,
      ),
    );
  }

  void _resendCode() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_hasCarriedIdentifier &&
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final identifier = _effectiveIdentifier;
    if (identifier.isEmpty) {
      SnackBarUtils.showWarning(
        context,
        context.l10n.validationIdentifierRequired,
      );
      return;
    }

    final useEmailField = widget.isIdentifierEmail || identifier.contains('@');
    context.read<AuthBloc>().add(
      AuthResendConfirmationRequested(
        email: useEmailField ? identifier : null,
        usernameOrEmail: useEmailField ? null : identifier,
      ),
    );
  }

  void _navigateDone(bool isAuthenticated) {
    _countdowns.cancelRedirectCountdown();
    context.go(isAuthenticated ? '/' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screenTitle = _isEmailChange
        ? l10n.confirmEmailChangeTitle
        : l10n.confirmEmailTitle;

    return AuthAppShell(
      title: screenTitle,
      maxWidth: double.infinity,
      useGlassCard: false,
      centerOnMobile: true,
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (prev, curr) {
          final isExpected =
              curr.actionOrigin == _expectedOrigin ||
              (!_isEmailChange &&
                  curr.actionOrigin == AuthActionOrigin.resendConfirmation);
          if (!isExpected) return false;
          return (curr.emailConfirmed && !prev.emailConfirmed) ||
              (prev.actionTimestamp != curr.actionTimestamp &&
                  curr.actionTimestamp != null);
        },
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.emailConfirmed) {
            if (_isAutoDeepLinkInFlight) {
              setState(() => _isAutoDeepLinkInFlight = false);
            }
            _countdowns.startRedirectCountdown(
              onExpired: () {
                if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                _navigateDone(context.read<AuthBloc>().state.isAuthenticated);
              },
            );
            return;
          }

          if (state.actionOrigin == AuthActionOrigin.resendConfirmation) {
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
            if (_isAutoDeepLinkInFlight) {
              setState(() => _isAutoDeepLinkInFlight = false);
            }
            SnackBarUtils.showError(context, state.errorMessage!);
            if (!_isEmailChange && !_isGuidDeepLink) {
              setState(() {
                _hasOtpError = true;
                _otpValue = '';
              });
              _otpKey.currentState?.clear(
                requestFocus: !state.otpAttemptsLockedOut,
              );
            }
          }
        },
        builder: (context, state) {
          final isOrigin = state.actionOrigin == _expectedOrigin;
          final isSubmitting = state.isSubmitting && isOrigin;
          final isConfirmed = isOrigin && state.emailConfirmed;
          final isResendOrigin =
              state.actionOrigin == AuthActionOrigin.resendConfirmation;
          final isLockedOut = !_isEmailChange && state.otpAttemptsLockedOut;

          final Widget body;
          if (isSubmitting && _isAutoDeepLinkInFlight) {
            body = AppLoadingStatusView(
              message: l10n.verifyingEmail,
              icon: _isEmailChange ? AppIcons.email : AppIcons.verified,
            );
          } else if (isConfirmed) {
            body = ListenableBuilder(
              listenable: _countdowns,
              builder: (_, _) => AuthRedirectSuccessView(
                title: _isEmailChange
                    ? l10n.emailChangeConfirmedTitle
                    : l10n.emailConfirmedTitle,
                message: state.successMessage,
                countdownSeconds: _countdowns.redirectSeconds,
                onContinue: () => _navigateDone(state.isAuthenticated),
              ),
            );
          } else if (_isEmailChange || _isGuidDeepLink) {
            body = ConfirmEmailGuidForm(
              formKey: _formKey,
              codeController: _codeController,
              screenTitle: screenTitle,
              isEmailChange: _isEmailChange,
              isSubmitting: isSubmitting,
              codeServerError: isOrigin ? state.firstFieldError('code') : null,
              onPasteGuid: _pasteGuidFromClipboard,
              onSubmit: _submitGuid,
              onBackToLogin: () =>
                  context.go(state.isAuthenticated ? '/' : '/login'),
            );
          } else {
            final subtitle = _hasCarriedIdentifier
                ? l10n.otpConfirmSentToInstruction(
                    widget.initialIdentifier!.trim(),
                  )
                : l10n.otpConfirmInstruction;

            body = ListenableBuilder(
              listenable: _countdowns,
              builder: (_, _) => ConfirmEmailOtpForm(
                formKey: _formKey,
                otpKey: _otpKey,
                identifierController: _identifierController,
                screenTitle: screenTitle,
                subtitle: subtitle,
                hasCarriedIdentifier: _hasCarriedIdentifier,
                isSubmitting: isSubmitting,
                isResendingCode: state.isResendingCode,
                isResendOrigin: isResendOrigin,
                isLockedOut: isLockedOut,
                hasOtpError: _hasOtpError,
                cooldownSeconds: _countdowns.cooldownSeconds,
                identifierServerError: (isOrigin || isResendOrigin)
                    ? (state.firstFieldError('email') ??
                          state.firstFieldError('usernameOrEmail'))
                    : null,
                onOtpChanged: (val) => setState(() {
                  _otpValue = val;
                  if (_hasOtpError) _hasOtpError = false;
                }),
                onPasteOtp: _pasteOtpFromClipboard,
                onSubmitOtp: _submitOtpManual,
                onResendCode: _resendCode,
                onBackToLogin: () =>
                    context.go(state.isAuthenticated ? '/' : '/login'),
              ),
            );
          }

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: body),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: body),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: screenTitle,
                subtitle: _isEmailChange
                    ? l10n.pasteCodeInstruction
                    : l10n.otpConfirmInstruction,
              ),
              content: body,
            ),
          );
        },
      ),
    );
  }
}
