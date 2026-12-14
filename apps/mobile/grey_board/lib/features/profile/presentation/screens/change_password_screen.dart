import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../bloc/account_security_cubit.dart';
import '../bloc/account_security_state.dart';
import '../widgets/change_password_form.dart';
import '../widgets/components/security_form_desktop_layout.dart';
import '../widgets/components/security_form_mobile_layout.dart';
import '../widgets/components/security_form_tablet_layout.dart';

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
  bool _showPasswordHints = false;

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
  }

  @override
  void dispose() {
    _newPasswordFocus.dispose();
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
                ? ChangePasswordSuccessView(
                    message: state.successMessage?.isNotEmpty == true
                        ? state.successMessage!
                        : l10n.passwordChangedToast,
                    onDone: () => Navigator.of(context).maybePop(),
                  )
                : ChangePasswordForm(
                    formKey: _formKey,
                    currentPasswordController: _currentPasswordController,
                    newPasswordController: _newPasswordController,
                    confirmPasswordController: _confirmPasswordController,
                    currentPasswordFocus: _currentPasswordFocus,
                    newPasswordFocus: _newPasswordFocus,
                    confirmPasswordFocus: _confirmPasswordFocus,
                    isSubmitting: state.isSubmitting,
                    showPasswordHints: _showPasswordHints,
                    currentPasswordServerError: state.firstFieldError(
                      'currentPassword',
                    ),
                    newPasswordServerError: state.firstFieldError(
                      'newPassword',
                    ),
                    confirmNewPasswordServerError: state.firstFieldError(
                      'confirmNewPassword',
                    ),
                    onSubmit: _submit,
                  );

            return AdaptiveLayoutManager(
              mobileLayout: (_) => SecurityFormMobileLayout(content: content),
              tabletLayout: (_) => SecurityFormTabletLayout(content: content),
              desktopLayout: (_) => SecurityFormDesktopLayout(content: content),
            );
          },
        ),
      ),
    );
  }
}
