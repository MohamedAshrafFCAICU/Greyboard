import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/account_security_cubit.dart';
import '../bloc/account_security_state.dart';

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
    final theme = Theme.of(context);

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
                        l10n.verificationEmailSentTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.verificationEmailSentBody(
                          state.pendingNewEmail ?? '',
                        ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppActionButton(
                        key: const Key('change_email_enter_code_button'),
                        label: l10n.enterEmailChangeCodeAction,
                        icon: AppIcons.key,
                        height: 52.0,
                        borderRadius: 14.0,
                        onPressed: () =>
                            context.push(AppRouter.confirmEmailChangePath),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: Text(l10n.doneAction),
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
                            icon: AppIcons.email,
                            iconColor: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            l10n.changeEmailTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.changeEmailDescription,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppTextField(
                            key: const Key('change_email_input'),
                            controller: _newEmailController,
                            label: l10n.newEmailLabel,
                            hintText: l10n.emailHint,
                            enabled: !state.isSubmitting,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.email],
                            prefixIcon: const Icon(AppIcons.email, size: 18),
                            errorText: state.firstFieldError('newEmail'),
                            validator: (v) =>
                                CountryDialConstants.validateEmail(
                                  v,
                                  l10n: l10n,
                                ),
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppActionButton(
                            key: const Key('change_email_submit_button'),
                            label: l10n.sendVerificationEmailAction,
                            loadingLabel: l10n.sendingVerificationEmail,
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
                constraints: const BoxConstraints(maxWidth: 520),
                child: AppContentCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: content,
                ),
              ),
              desktopLayout: (_) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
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
