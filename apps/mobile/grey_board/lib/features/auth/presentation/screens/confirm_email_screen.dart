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
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_header_badge.dart';
import '../widgets/components/auth_secondary_layouts.dart';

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
  late final TextEditingController _codeController;
  late final TextEditingController _identifierController;

  Timer? _countdownTimer;
  Timer? _cooldownTimer;
  int _countdown = 5;
  int _cooldownSeconds = 0;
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
      _startResendCooldown(widget.initialCooldownSeconds);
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

      if (AuthCodeExtractor.isSixDigitOtp(initial)) {
        final otp = AuthCodeExtractor.extractSixDigitOtp(initial);
        if (otp != null) {
          _otpValue = otp;
          _otpKey.currentState?.setCode(otp, notify: false);
        }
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

    if (_isEmailChange) {
      _codeController.text = nextCode;
      setState(() => _isAutoDeepLinkInFlight = true);
      context.read<AuthBloc>().add(
        AuthConfirmEmailRequested(code: nextCode, isEmailChange: true),
      );
      return;
    }

    if (AuthCodeExtractor.isGuid(nextCode)) {
      _codeController.text = nextCode;
      setState(() => _isAutoDeepLinkInFlight = true);
      context.read<AuthBloc>().add(
        AuthConfirmEmailRequested(code: nextCode, isEmailChange: false),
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
    _countdownTimer?.cancel();
    _cooldownTimer?.cancel();
    _codeController.dispose();
    _identifierController.dispose();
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
          final isAuth = context.read<AuthBloc>().state.isAuthenticated;
          context.go(isAuth ? '/' : '/login');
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

  Future<void> _pasteGuidFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final extracted = AuthCodeExtractor.extract(raw);
    if (extracted.isEmpty || !mounted) return;
    _codeController.text = extracted;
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

  void _submitEmailChangeGuid() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthConfirmEmailRequested(
        code: _codeController.text.trim(),
        isEmailChange: true,
      ),
    );
  }

  void _dispatchOtpConfirmation(String otp) {
    final identifier = _effectiveIdentifier;
    final useEmailField = widget.isIdentifierEmail || identifier.contains('@');
    context.read<AuthBloc>().add(
      AuthConfirmEmailRequested(
        code: otp,
        email: useEmailField ? identifier : null,
        usernameOrEmail: useEmailField ? null : identifier,
        isEmailChange: false,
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

    _dispatchOtpConfirmation(currentCode);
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final screenTitle = _isEmailChange
        ? l10n.confirmEmailChangeTitle
        : l10n.confirmEmailTitle;

    return AuthAppShell(
      title: screenTitle,
      maxWidth: isDesktop ? 1060 : 500,
      useGlassCard: !isDesktop,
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
            _startRedirectCountdown();
            return;
          }

          if (state.actionOrigin == AuthActionOrigin.resendConfirmation) {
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

          Widget body;
          if (isSubmitting && _isAutoDeepLinkInFlight) {
            body = Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.verifyingEmail,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          } else if (isConfirmed) {
            body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppHeaderBadge.success(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _isEmailChange
                      ? l10n.emailChangeConfirmedTitle
                      : l10n.emailConfirmedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (state.successMessage != null &&
                    state.successMessage!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    state.successMessage!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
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
                    context.go(state.isAuthenticated ? '/' : '/login');
                  },
                ),
              ],
            );
          } else if (_isEmailChange || _isGuidDeepLink) {
            // Strictly GUID-only mode for Email Change & GUID deep-link retry.
            body = Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AuthHeaderBadge(
                    icon: _isEmailChange ? AppIcons.email : AppIcons.key,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    screenTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.pasteCodeInstruction,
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
                    enabled: !isSubmitting,
                    textStyle: AppTypography.tabularFigures(
                      base: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                    prefixIcon: const Icon(AppIcons.key, size: 18),
                    errorText: isOrigin ? state.firstFieldError('code') : null,
                    suffixIcon: IconButton(
                      icon: const Icon(AppIcons.copy, size: 18),
                      tooltip: l10n.pasteFromClipboardTooltip,
                      onPressed: isSubmitting ? null : _pasteGuidFromClipboard,
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? l10n.validationCodeRequired
                        : null,
                    onFieldSubmitted: (_) {
                      if (isSubmitting) return;
                      if (_isEmailChange) {
                        _submitEmailChangeGuid();
                      } else if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthBloc>().add(
                          AuthConfirmEmailRequested(
                            code: _codeController.text.trim(),
                            isEmailChange: false,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppActionButton(
                    label: l10n.verifyCodeAction,
                    loadingLabel: l10n.verifyingEmail,
                    isLoading: isSubmitting,
                    height: 52.0,
                    borderRadius: 14.0,
                    onPressed: isSubmitting
                        ? null
                        : (_isEmailChange
                              ? _submitEmailChangeGuid
                              : () {
                                  if (!(_formKey.currentState?.validate() ??
                                      false)) {
                                    return;
                                  }
                                  context.read<AuthBloc>().add(
                                    AuthConfirmEmailRequested(
                                      code: _codeController.text.trim(),
                                      isEmailChange: false,
                                    ),
                                  );
                                }),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => context.go(
                            state.isAuthenticated ? '/' : '/login',
                          ),
                    child: Text(l10n.backToLoginAction),
                  ),
                ],
              ),
            );
          } else {
            // 6-digit OTP verification flow (registration / unverified login)
            final subtitle = _hasCarriedIdentifier
                ? l10n.otpConfirmSentToInstruction(
                    widget.initialIdentifier!.trim(),
                  )
                : l10n.otpConfirmInstruction;

            body = Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AuthHeaderBadge(icon: AppIcons.email),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    screenTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (!_hasCarriedIdentifier) ...[
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      controller: _identifierController,
                      label: l10n.identifierEmailOrUsernameLabel,
                      hintText: l10n.identifierEmailOrUsernameHint,
                      enabled: !state.isSubmitting && !state.isResendingCode,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      prefixIcon: const Icon(AppIcons.email, size: 18),
                      errorText: (isOrigin || isResendOrigin)
                          ? (state.firstFieldError('email') ??
                                state.firstFieldError('usernameOrEmail'))
                          : null,
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? l10n.validationIdentifierRequired
                          : null,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SegmentedOtpInput(
                    key: _otpKey,
                    length: 6,
                    enabled:
                        !isSubmitting && !state.isResendingCode && !isLockedOut,
                    hasError: _hasOtpError || isLockedOut,
                    autofocus: _hasCarriedIdentifier,
                    pasteExtractor: AuthCodeExtractor.extractSixDigitOtp,
                    onChanged: (val) {
                      setState(() {
                        _otpValue = val;
                        if (_hasOtpError) _hasOtpError = false;
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed:
                          (isSubmitting || state.isResendingCode || isLockedOut)
                          ? null
                          : _pasteOtpFromClipboard,
                      icon: const Icon(AppIcons.copy, size: 16),
                      label: Text(l10n.pasteFromClipboardTooltip),
                    ),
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
                          color: theme.colorScheme.error.withValues(alpha: 0.4),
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
                  const SizedBox(height: AppSpacing.lg),
                  AppActionButton(
                    label: l10n.verifyCodeAction,
                    loadingLabel: l10n.verifyingEmail,
                    isLoading: isSubmitting,
                    height: 52.0,
                    borderRadius: 14.0,
                    onPressed:
                        (isSubmitting || state.isResendingCode || isLockedOut)
                        ? null
                        : _submitOtpManual,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (isLockedOut)
                    AppActionButton(
                      label: _cooldownSeconds > 0
                          ? l10n.resendCodeInSeconds(_cooldownSeconds)
                          : l10n.resendCodeAction,
                      loadingLabel: l10n.resendingCodeAction,
                      isLoading: state.isResendingCode && isResendOrigin,
                      variant: AppButtonVariant.outline,
                      height: 52.0,
                      borderRadius: 14.0,
                      onPressed:
                          (_cooldownSeconds > 0 ||
                              state.isResendingCode ||
                              isSubmitting)
                          ? null
                          : _resendCode,
                    )
                  else
                    TextButton(
                      onPressed:
                          (_cooldownSeconds > 0 ||
                              state.isResendingCode ||
                              isSubmitting)
                          ? null
                          : _resendCode,
                      child: Text(
                        state.isResendingCode
                            ? l10n.resendingCodeAction
                            : (_cooldownSeconds > 0
                                  ? l10n.resendCodeInSeconds(_cooldownSeconds)
                                  : l10n.resendCodeAction),
                      ),
                    ),
                  TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => context.go(
                            state.isAuthenticated ? '/' : '/login',
                          ),
                    child: Text(l10n.backToLoginAction),
                  ),
                ],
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
              content: GlassContainer(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: body,
              ),
            ),
          );
        },
      ),
    );
  }
}
