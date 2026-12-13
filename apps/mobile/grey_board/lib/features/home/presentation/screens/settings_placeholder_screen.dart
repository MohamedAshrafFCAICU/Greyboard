import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

/// Standalone settings screen used primarily by Admin `/settings` route,
/// composing [PreferencesSectionGroup] and an authenticated Logout action.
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
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: AppActionButton(
                  label: context.l10n.logout,
                  icon: AppIcons.logout,
                  variant: AppButtonVariant.danger,
                  isLoading: authState.isSubmitting,
                  onPressed: authState.isSubmitting
                      ? null
                      : () => _confirmLogout(context),
                ),
              );
            },
          ),
      ],
    );

    return FeatureSubScreenShell(
      isStandalone: isStandalone,
      title: context.l10n.navSettings,
      titleIcon: AppIcons.settingsFill,
      body: listBody,
    );
  }
}
