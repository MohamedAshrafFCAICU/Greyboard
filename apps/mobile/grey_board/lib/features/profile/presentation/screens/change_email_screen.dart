import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../bloc/account_security_cubit.dart';
import '../bloc/account_security_state.dart';
import '../widgets/change_email_form.dart';
import '../widgets/components/security_form_desktop_layout.dart';
import '../widgets/components/security_form_mobile_layout.dart';
import '../widgets/components/security_form_tablet_layout.dart';

class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newEmailController = TextEditingController();
  late final AccountSecurityCubit _cubit;
  bool _ownsCubit = false;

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
    _newEmailController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    _cubit.submitEmailChange(_newEmailController.text);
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
        title: l10n.changeEmailTitle,
        titleIcon: AppIcons.email,
        body: BlocConsumer<AccountSecurityCubit, AccountSecurityState>(
          listenWhen: (prev, curr) =>
              prev.actionTimestamp != curr.actionTimestamp &&
              curr.actionTimestamp != null,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              SnackBarUtils.showError(context, state.errorMessage!);
            }
          },
          builder: (context, state) {
            final Widget content = state.emailChangeSent
                ? ChangeEmailSentView(
                    pendingNewEmail: state.pendingNewEmail ?? '',
                    onEnterCode: () =>
                        context.push(AppRouter.confirmEmailChangePath),
                    onDone: () => Navigator.of(context).maybePop(),
                  )
                : ChangeEmailForm(
                    formKey: _formKey,
                    newEmailController: _newEmailController,
                    isSubmitting: state.isSubmitting,
                    newEmailServerError: state.firstFieldError('newEmail'),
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
