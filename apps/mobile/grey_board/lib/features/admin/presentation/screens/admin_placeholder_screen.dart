import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_status_badge.dart';

class AdminPlaceholderScreen extends StatefulWidget {
  final ISessionController? sessionController;

  const AdminPlaceholderScreen({this.sessionController, super.key});

  @override
  State<AdminPlaceholderScreen> createState() => _AdminPlaceholderScreenState();
}

class _AdminPlaceholderScreenState extends State<AdminPlaceholderScreen> {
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
    final theme = Theme.of(context);
    final session = _sessionController;

    Widget buildBody(SessionOverview overview) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppLayout.bottomSafeClearance(context),
            ),
            children: [
              AppContentCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          AppIcons.adminFill,
                          size: 30,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            l10n.adminPlaceholderTitle,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        AppStatusBadge(
                          label: overview.role,
                          icon: AppIcons.verified,
                          variant: AppStatusBadgeVariant.info,
                        ),
                      ],
                    ),
                    if (overview.isAuthenticated &&
                        overview.email.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${l10n.signedInAsLabel}: ${overview.fullName} (\u2066${overview.email}\u2069)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.adminPlaceholderSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppActionButton(
                      label: l10n.logout,
                      icon: AppIcons.logout,
                      variant: AppButtonVariant.danger,
                      isLoading: overview.isLoggingOut,
                      onPressed: overview.isLoggingOut || session == null
                          ? null
                          : () => _confirmLogout(context, session),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (session == null) {
      return buildBody(SessionOverview.empty);
    }

    return StreamBuilder<SessionOverview>(
      initialData: session.current,
      stream: session.stream,
      builder: (_, snapshot) =>
          buildBody(snapshot.data ?? SessionOverview.empty),
    );
  }
}
