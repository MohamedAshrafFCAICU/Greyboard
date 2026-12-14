import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/account_security_card.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';

/// Standalone settings screen used primarily by Admin `/settings` route,
/// composing [PreferencesSectionGroup], [AccountSecurityCard], and an
/// authenticated Logout action bounded to `maxWidth: 1200` on desktop.
class SettingsPlaceholderScreen extends StatefulWidget {
  final bool isStandalone;
  final ISessionController? sessionController;

  const SettingsPlaceholderScreen({
    this.isStandalone = false,
    this.sessionController,
    super.key,
  });

  @override
  State<SettingsPlaceholderScreen> createState() =>
      _SettingsPlaceholderScreenState();
}

class _SettingsPlaceholderScreenState extends State<SettingsPlaceholderScreen> {
  ISessionController? _sessionController;

  @override
  void initState() {
    super.initState();
    _sessionController =
        widget.sessionController ??
        (sl.isRegistered<ISessionController>()
            ? sl<ISessionController>()
            : null);
  }

  Future<void> _confirmLogout(
    BuildContext context,
    ISessionController session,
  ) async {
    await AppDialog.confirmLogout(context, onConfirmed: session.requestLogout);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = _sessionController;

    final listBody = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            widget.isStandalone
                ? AppLayout.subScreenBottomClearance(context)
                : AppLayout.bottomShellClearance(context),
          ),
          children: [
            const PreferencesSectionGroup(),
            if (session != null)
              StreamBuilder<SessionOverview>(
                initialData: session.current,
                stream: session.stream,
                builder: (context, snapshot) {
                  final overview = snapshot.data ?? SessionOverview.empty;
                  if (!overview.isAuthenticated) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.md),
                      AccountSecurityCard(
                        changeEmailTileKey: const Key(
                          'settings_change_email_tile',
                        ),
                        changePasswordTileKey: const Key(
                          'settings_change_password_tile',
                        ),
                        email: overview.email,
                        onChangeEmailTap: () =>
                            context.push(AppRouter.changeEmailPath),
                        onChangePasswordTap: () =>
                            context.push(AppRouter.changePasswordPath),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppActionButton(
                        label: l10n.logout,
                        icon: AppIcons.logout,
                        variant: AppButtonVariant.danger,
                        isLoading: overview.isLoggingOut,
                        onPressed: overview.isLoggingOut
                            ? null
                            : () => _confirmLogout(context, session),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );

    return FeatureSubScreenShell(
      isStandalone: widget.isStandalone,
      title: l10n.navSettings,
      titleIcon: AppIcons.settingsFill,
      body: listBody,
    );
  }
}
