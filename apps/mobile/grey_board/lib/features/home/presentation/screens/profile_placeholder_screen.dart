import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class ProfilePlaceholderScreen extends StatelessWidget {
  const ProfilePlaceholderScreen({super.key});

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

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    final first = String.fromCharCode(parts.first.runes.first);
    if (parts.length == 1) return first.toUpperCase();
    final last = String.fromCharCode(parts.last.runes.first);
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final session = state.session;
        final fullName = session?.userFullName ?? '';
        final displayName = fullName.trim().isNotEmpty
            ? fullName.trim()
            : l10n.navProfile;
        final email = session?.email ?? '';
        final role = session?.role ?? 'User';
        final initials = _initials(fullName);

        final identityCard = _IdentityHeaderCard(
          displayName: displayName,
          initials: initials,
          email: email,
          roleText: '${l10n.roleLabel}: $role',
          subtitle: l10n.profilePlaceholderSubtitle,
        );

        final logoutButton = AppActionButton(
          label: l10n.logout,
          icon: AppIcons.logout,
          variant: AppButtonVariant.danger,
          isLoading: state.isSubmitting,
          onPressed: state.isSubmitting ? null : () => _confirmLogout(context),
        );

        Widget buildSingleColumnLayout() {
          return ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppLayout.bottomShellClearance(context),
            ),
            children: [
              identityCard,
              const SizedBox(height: AppSpacing.md),
              const PreferencesSectionGroup(),
              const SizedBox(height: AppSpacing.lg),
              logoutButton,
            ],
          );
        }

        return AdaptiveLayoutManager(
          mobileLayout: (_) => buildSingleColumnLayout(),
          tabletLayout: (_) => buildSingleColumnLayout(),
          desktopLayout: (context) {
            return SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppLayout.bottomShellClearance(context),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            identityCard,
                            const SizedBox(height: AppSpacing.lg),
                            logoutButton,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      const Expanded(flex: 7, child: PreferencesSectionGroup()),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _IdentityHeaderCard extends StatelessWidget {
  final String displayName;
  final String initials;
  final String email;
  final String roleText;
  final String subtitle;

  const _IdentityHeaderCard({
    required this.displayName,
    required this.initials,
    required this.email,
    required this.roleText,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: isDark ? 0.18 : 0.12,
                ),
                child: initials.isNotEmpty
                    ? Text(
                        initials,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Icon(
                        AppIcons.profileFill,
                        size: 28,
                        color: theme.colorScheme.primary,
                      ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '\u2066$email\u2069',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: isDark ? 0.16 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      child: Text(
                        roleText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
