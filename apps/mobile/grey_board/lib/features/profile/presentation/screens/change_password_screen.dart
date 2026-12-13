import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/domain/password_policy_status.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/password_requirements_checklist.dart';
import '../bloc/account_security_cubit.dart';
import '../bloc/account_security_state.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _currentPasswordFocus = FocusNode();
  final _newPasswordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  late final AccountSecurityCubit _cubit;
  bool _ownsCubit = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _showPasswordHints = false;

  void _onNewPasswordFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    AccountSecurityCubit? existing;
    try {
      existing = context.read<AccountSecurityCubit>();
    } catch (_) {
      existing = null;
    }
    if (existing != null) {
      _cubit = existing;
    } else {
      _cubit = sl<AccountSecurityCubit>();
      _ownsCubit = true;
    }
    _newPasswordFocus.addListener(_onNewPasswordFocusChanged);
  }

  @override
  void dispose() {
    _newPasswordFocus
      ..removeListener(_onNewPasswordFocusChanged)
      ..dispose();
    _currentPasswordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _showPasswordHints = true);
      return;
    }
    TextInput.finishAutofillContext();
    _cubit.submitPasswordChange(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
      confirmNewPassword: _confirmPasswordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocProvider<AccountSecurityCubit>.value(
      value: _cubit,
      child: FeatureSubScreenShell(
        isStandalone: true,
        centerContent: true,
        hideMobileTitle: true,
        title: l10n.changePasswordTitle,
        titleIcon: AppIcons.lock,
        body: BlocConsumer<AccountSecurityCubit, AccountSecurityState>(
          listenWhen: (prev, curr) =>
              prev.actionTimestamp != curr.actionTimestamp &&
              curr.actionTimestamp != null,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state.passwordChanged) {
              SnackBarUtils.showSuccess(
                context,
                state.successMessage?.isNotEmpty == true
                    ? state.successMessage!
                    : l10n.passwordChangedToast,
              );
              _currentPasswordController.clear();
              _newPasswordController.clear();
              _confirmPasswordController.clear();
              return;
            }
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              SnackBarUtils.showError(context, state.errorMessage!);
            }
          },
          builder: (context, state) {
            final Widget content = state.passwordChanged
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppHeaderBadge(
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
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        state.successMessage?.isNotEmpty == true
                            ? state.successMessage!
                            : l10n.passwordChangedToast,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppActionButton(
                        label: l10n.doneAction,
                        height: 52.0,
                        borderRadius: 14.0,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  )
                : AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppHeaderBadge(
                            icon: AppIcons.lock,
                            iconColor: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            l10n.changePasswordTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.changePasswordDescription,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppTextField(
                            key: const Key('change_password_current_input'),
                            controller: _currentPasswordController,
                            focusNode: _currentPasswordFocus,
                            label: l10n.currentPasswordLabel,
                            hintText: l10n.currentPasswordHint,
                            enabled: !state.isSubmitting,
                            obscureText: _obscureCurrent,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.password],
                            prefixIcon: const Icon(AppIcons.lock, size: 18),
                            errorText: state.firstFieldError('currentPassword'),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureCurrent
                                    ? AppIcons.passwordHidden
                                    : AppIcons.passwordVisible,
                                size: 18,
                              ),
                              onPressed: () => setState(
                                () => _obscureCurrent = !_obscureCurrent,
                              ),
                            ),
                            validator: (val) => (val == null || val.isEmpty)
                                ? l10n.validationCurrentPasswordRequired
                                : null,
                            onFieldSubmitted: (_) =>
                                _newPasswordFocus.requestFocus(),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            key: const Key('change_password_new_input'),
                            controller: _newPasswordController,
                            focusNode: _newPasswordFocus,
                            label: l10n.newPasswordLabel,
                            hintText: l10n.newPasswordHint,
                            enabled: !state.isSubmitting,
                            obscureText: _obscureNew,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            prefixIcon: const Icon(AppIcons.key, size: 18),
                            errorText: state.firstFieldError('newPassword'),
                            onChanged: (_) => setState(() {}),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureNew
                                    ? AppIcons.passwordHidden
                                    : AppIcons.passwordVisible,
                                size: 18,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureNew = !_obscureNew),
                            ),
                            validator: (val) {
                              final raw = val ?? '';
                              if (raw.isEmpty) {
                                return l10n.validationPasswordRequired;
                              }
                              if (!PasswordPolicyStatus.evaluate(raw).isValid) {
                                return l10n.validationPasswordPolicy;
                              }
                              if (raw == _currentPasswordController.text) {
                                return l10n.validationNewPasswordSameAsCurrent;
                              }
                              return null;
                            },
                            onFieldSubmitted: (_) =>
                                _confirmPasswordFocus.requestFocus(),
                          ),
                          PasswordRequirementsChecklist(
                            password: _newPasswordController.text,
                            isExpanded:
                                _newPasswordFocus.hasFocus ||
                                _newPasswordController.text.isNotEmpty ||
                                _showPasswordHints ||
                                state.firstFieldError('newPassword') != null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            key: const Key('change_password_confirm_input'),
                            controller: _confirmPasswordController,
                            focusNode: _confirmPasswordFocus,
                            label: l10n.confirmNewPasswordLabel,
                            hintText: l10n.confirmNewPasswordHint,
                            enabled: !state.isSubmitting,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            prefixIcon: const Icon(AppIcons.key, size: 18),
                            errorText: state.firstFieldError(
                              'confirmNewPassword',
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? AppIcons.passwordHidden
                                    : AppIcons.passwordVisible,
                                size: 18,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                            validator: (val) {
                              final raw = val ?? '';
                              if (raw.isEmpty) {
                                return l10n.validationConfirmPasswordRequired;
                              }
                              if (raw != _newPasswordController.text) {
                                return l10n.validationPasswordsMismatch;
                              }
                              return null;
                            },
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppActionButton(
                            key: const Key('change_password_submit_button'),
                            label: l10n.updatePasswordAction,
                            loadingLabel: l10n.updatingPassword,
                            height: 52.0,
                            borderRadius: 14.0,
                            isLoading: state.isSubmitting,
                            onPressed: state.isSubmitting ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                  );

            return AdaptiveLayoutManager(
              mobileLayout: (_) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: content,
              ),
              tabletLayout: (_) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: AppContentCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: content,
                ),
              ),
              desktopLayout: (_) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: AppContentCard(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: content,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
