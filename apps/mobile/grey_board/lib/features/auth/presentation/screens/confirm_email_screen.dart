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
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_header_badge.dart';
import '../widgets/components/auth_secondary_layouts.dart';

enum ConfirmEmailMode { registration, emailChange }

class ConfirmEmailScreen extends StatefulWidget {
  final String? initialCode;
  final ConfirmEmailMode mode;

  const ConfirmEmailScreen({
    this.initialCode,
    this.mode = ConfirmEmailMode.registration,
    super.key,
  });

  @override
  State<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends State<ConfirmEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;

  Timer? _countdownTimer;
  int _countdown = 5;
  bool _autoSubmitted = false;

  bool get _isEmailChange => widget.mode == ConfirmEmailMode.emailChange;
  AuthActionOrigin get _expectedOrigin => _isEmailChange
      ? AuthActionOrigin.confirmEmailChange
      : AuthActionOrigin.confirmEmail;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCode?.trim() ?? '';
    _codeController = TextEditingController(text: initial);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());
      if (initial.isNotEmpty && !_autoSubmitted) {
        _autoSubmitted = true;
        context.read<AuthBloc>().add(
          AuthConfirmEmailRequested(
            code: initial,
            isEmailChange: _isEmailChange,
          ),
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant ConfirmEmailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = widget.initialCode?.trim() ?? '';
    if (nextCode.isNotEmpty && nextCode != _codeController.text.trim()) {
      _codeController.text = nextCode;
      context.read<AuthBloc>().add(
        AuthConfirmEmailRequested(
          code: nextCode,
          isEmailChange: _isEmailChange,
        ),
      );
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _codeController.dispose();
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

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final extracted = AuthCodeExtractor.extract(raw);
    if (extracted.isEmpty || !mounted) return;
    _codeController.text = extracted;
  }

  void _submitManual() {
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
        listenWhen: (prev, curr) =>
            curr.actionOrigin == _expectedOrigin &&
            ((curr.emailConfirmed && !prev.emailConfirmed) ||
                (prev.actionTimestamp != curr.actionTimestamp &&
                    curr.errorMessage != null &&
                    curr.errorMessage!.isNotEmpty)),
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state.emailConfirmed) {
            _startRedirectCountdown();
            return;
          }
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
          }
        },
        builder: (context, state) {
          final isOrigin = state.actionOrigin == _expectedOrigin;
          final isConfirmed = isOrigin && state.emailConfirmed;

          Widget body;
          if (state.isSubmitting && isOrigin) {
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
                const AuthHeaderBadge(
                  icon: AppIcons.checkmarkCircle,
                  iconColor: AppColors.success,
                ),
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
          } else {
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
                    textStyle: AppTypography.tabularFigures(
                      base: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                    prefixIcon: const Icon(AppIcons.key, size: 18),
                    errorText: isOrigin ? state.firstFieldError('code') : null,
                    suffixIcon: IconButton(
                      icon: const Icon(AppIcons.copy, size: 18),
                      tooltip: l10n.pasteFromClipboardTooltip,
                      onPressed: _pasteFromClipboard,
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? l10n.validationCodeRequired
                        : null,
                    onSubmitted: (_) => _submitManual(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppActionButton(
                    label: l10n.verifyCodeAction,
                    height: 52.0,
                    borderRadius: 14.0,
                    onPressed: _submitManual,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () =>
                        context.go(state.isAuthenticated ? '/' : '/login'),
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
                subtitle: l10n.pasteCodeInstruction,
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
