import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

/// Standalone settings screen used primarily by Admin `/settings` route,
/// composing [PreferencesSectionGroup], Account Security actions, and an
/// authenticated Logout action.
class SettingsPlaceholderScreen extends StatelessWidget {
  final bool isStandalone;

  const SettingsPlaceholderScreen({this.isStandalone = false, super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.logoutConfirmTitle,
      message: l10n.logoutConfirmMessage,
      confirmLabel: l10n.logout,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.logout,
    );
    if (confirmed && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasAuthBloc = sl.isRegistered<AuthBloc>();

    final listBody = ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        isStandalone
            ? AppLayout.subScreenBottomClearance(context)
            : AppLayout.bottomShellClearance(context),
      ),
      children: [
        const PreferencesSectionGroup(),
        if (hasAuthBloc)
          BlocBuilder<AuthBloc, AuthState>(
            bloc: sl<AuthBloc>(),
            builder: (context, authState) {
              if (!authState.isAuthenticated) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  AppContentCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              AppIcons.shield,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.accountSecurityTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ListTile(
                          key: const Key('settings_change_email_tile'),
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            AppIcons.email,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          title: Text(l10n.changeEmailTitle),
                          subtitle: Text(
                            authState.session?.email.isNotEmpty == true
                                ? '\u2066${authState.session!.email}\u2069'
                                : l10n.changeEmailSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            AppIcons.chevronForward,
                            size: 20,
                          ),
                          onTap: () => context.push(AppRouter.changeEmailPath),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          key: const Key('settings_change_password_tile'),
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            AppIcons.lock,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          title: Text(l10n.changePasswordTitle),
                          subtitle: Text(
                            l10n.changePasswordSubtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            AppIcons.chevronForward,
                            size: 20,
                          ),
                          onTap: () =>
                              context.push(AppRouter.changePasswordPath),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppActionButton(
                    label: l10n.logout,
                    icon: AppIcons.logout,
                    variant: AppButtonVariant.danger,
                    isLoading: authState.isSubmitting,
                    onPressed: authState.isSubmitting
                        ? null
                        : () => _confirmLogout(context),
                  ),
                ],
              );
            },
          ),
      ],
    );

    return FeatureSubScreenShell(
      isStandalone: isStandalone,
      title: l10n.navSettings,
      titleIcon: AppIcons.settingsFill,
      body: listBody,
    );
  }
}
