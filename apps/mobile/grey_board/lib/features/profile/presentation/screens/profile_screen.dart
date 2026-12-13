import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/entities/avatar_upload_input.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/components/profile_desktop_layout.dart';
import '../widgets/components/profile_mobile_layout.dart';
import '../widgets/components/profile_tablet_layout.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_editor_sheet.dart';
import '../widgets/profile_skeleton.dart';

typedef AvatarPickerCallback = Future<AvatarUploadInput?> Function(
  ImageSource source,
);

class ProfileScreen extends StatefulWidget {
  final AvatarPickerCallback? pickAvatarImage;

  const ProfileScreen({super.key, this.pickAvatarImage});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileBloc _profileBloc;
  bool _ownsBloc = false;

  @override
  void initState() {
    super.initState();
    ProfileBloc? existing;
    try {
      existing = context.read<ProfileBloc>();
    } catch (_) {
      existing = null;
    }

    if (existing != null) {
      _profileBloc = existing;
    } else {
      _profileBloc = sl<ProfileBloc>();
      _ownsBloc = true;
    }
    _profileBloc.add(const ProfileLoadRequested());
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _profileBloc.close();
    }
    super.dispose();
  }

  Future<AvatarUploadInput?> _defaultPickAvatar(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: MediaLimits.pickerMaxWidth,
      maxHeight: MediaLimits.pickerMaxHeight,
      imageQuality: MediaLimits.pickerImageQuality,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    final leafName = picked.name.isNotEmpty
        ? picked.name
        : picked.path.split(RegExp(r'[/\\]')).last;
    return AvatarUploadInput(
      filePath: picked.path,
      fileName: leafName,
      bytes: bytes,
    );
  }

  Future<void> _pickAndUploadAvatar(
    BuildContext context,
    ImageSource source,
  ) async {
    final picker = widget.pickAvatarImage ?? _defaultPickAvatar;
    final input = await picker(source);
    if (input == null || !mounted) return;
    _profileBloc.add(ProfileAvatarUploadRequested(input));
  }

  Future<void> _confirmRemoveAvatar(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.removePhotoConfirmTitle,
      message: l10n.removePhotoConfirmMessage,
      confirmLabel: l10n.removePhotoAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (confirmed && mounted) {
      _profileBloc.add(const ProfileAvatarDeleteRequested());
    }
  }

  Future<void> _showAvatarActionSheet(
    BuildContext context,
    UserProfile profile,
  ) async {
    HapticFeedback.lightImpact();
    final hasPicture =
        profile.pictureUrl != null && profile.pictureUrl!.trim().isNotEmpty;

    await showAppModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final sheetL10n = sheetCtx.l10n;

        return AppBottomSheetSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    sheetL10n.avatarSheetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                key: const Key('avatar_action_gallery'),
                leading: const Icon(AppIcons.photoLibrary),
                title: Text(sheetL10n.chooseFromGalleryAction),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickAndUploadAvatar(context, ImageSource.gallery);
                },
              ),
              ListTile(
                key: const Key('avatar_action_camera'),
                leading: const Icon(AppIcons.camera),
                title: Text(sheetL10n.takePhotoAction),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickAndUploadAvatar(context, ImageSource.camera);
                },
              ),
              if (hasPicture)
                ListTile(
                  key: const Key('avatar_action_remove'),
                  leading: Icon(AppIcons.trash, color: theme.colorScheme.error),
                  title: Text(
                    sheetL10n.removePhotoAction,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _confirmRemoveAvatar(context);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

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

  String _localizedMediaError(BuildContext context, MediaInputErrorCode code) {
    final l10n = context.l10n;
    return switch (code) {
      MediaInputErrorCode.fileTooLarge => l10n.mediaErrorTooLarge,
      MediaInputErrorCode.disallowedExtension ||
      MediaInputErrorCode.suspiciousFileName ||
      MediaInputErrorCode.invalidSignature => l10n.mediaErrorInvalidFormat,
      MediaInputErrorCode.unreadable ||
      MediaInputErrorCode.emptyFile => l10n.mediaErrorUnreadable,
    };
  }

  Future<void> _handleRefresh() async {
    _profileBloc.add(const ProfileLoadRequested(forceRefresh: true));
    await _profileBloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != ProfileStatus.loading,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider<ProfileBloc>.value(
      value: _profileBloc,
      child: BlocConsumer<ProfileBloc, ProfileState>(
        listenWhen: (prev, curr) =>
            curr.actionOrigin != ProfileActionOrigin.updateProfile &&
            prev.actionTimestamp != curr.actionTimestamp &&
            curr.actionTimestamp != null,
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;

          if (state.mediaErrorCode != null) {
            SnackBarUtils.showError(
              context,
              _localizedMediaError(context, state.mediaErrorCode!),
            );
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(context, state.actionError!);
            return;
          }
          if (state.actionOrigin == ProfileActionOrigin.uploadAvatar &&
              state.actionMessage != null) {
            SnackBarUtils.showSuccess(context, l10n.avatarUploadSuccessToast);
          } else if (state.actionOrigin == ProfileActionOrigin.deleteAvatar &&
              state.actionMessage != null) {
            SnackBarUtils.showSuccess(context, l10n.avatarDeleteSuccessToast);
          }
        },
        builder: (context, state) {
          return BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              if (!state.hasProfile &&
                  (state.status == ProfileStatus.initial ||
                      state.status == ProfileStatus.loading)) {
                return const ProfileSkeleton();
              }

              if (!state.hasProfile && state.status == ProfileStatus.error) {
                return _ProfileErrorState(
                  message: state.actionError ?? l10n.unexpectedError,
                  onRetry: () => _profileBloc.add(
                    const ProfileLoadRequested(forceRefresh: true),
                  ),
                );
              }

              final profile = state.profile!;
              final role = authState.session?.role ?? 'User';

              final logoutButton = AppActionButton(
                key: const Key('profile_identity_logout_button'),
                label: l10n.logout,
                icon: AppIcons.logout,
                variant: AppButtonVariant.tonalDanger,
                height: 44.0,
                isLoading: authState.isSubmitting,
                onPressed: authState.isSubmitting
                    ? null
                    : () => _confirmLogout(context),
              );

              final identityCard = _ProfileIdentityCard(
                profile: profile,
                role: role,
                avatarCacheVersion: state.avatarCacheVersion,
                isUploadingAvatar: state.isUploadingAvatar,
                onAvatarTap: () => _showAvatarActionSheet(context, profile),
                logoutButton: logoutButton,
              );

              final personalInfoCard = _PersonalInfoCard(
                profile: profile,
                onEditTap: () =>
                    ProfileEditorSheet.show(context, profile: profile),
              );

              final securityCard = _AccountSecurityCard(
                email: profile.email,
                onChangeEmailTap: () => context.push(AppRouter.changeEmailPath),
                onChangePasswordTap: () =>
                    context.push(AppRouter.changePasswordPath),
              );

              return AppRefreshIndicator(
                onRefresh: _handleRefresh,
                child: AdaptiveLayoutManager(
                  mobileLayout: (_) => ProfileMobileLayout(
                    identityCard: identityCard,
                    personalInfoCard: personalInfoCard,
                    securityCard: securityCard,
                    preferencesSection: const PreferencesSectionGroup(),
                  ),
                  tabletLayout: (_) => ProfileTabletLayout(
                    identityCard: identityCard,
                    personalInfoCard: personalInfoCard,
                    securityCard: securityCard,
                    preferencesSection: const PreferencesSectionGroup(),
                  ),
                  desktopLayout: (_) => ProfileDesktopLayout(
                    identityCard: identityCard,
                    personalInfoCard: personalInfoCard,
                    securityCard: securityCard,
                    preferencesSection: const PreferencesSectionGroup(),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  final UserProfile profile;
  final String role;
  final String? avatarCacheVersion;
  final bool isUploadingAvatar;
  final VoidCallback onAvatarTap;
  final Widget logoutButton;

  const _ProfileIdentityCard({
    required this.profile,
    required this.role,
    required this.avatarCacheVersion,
    required this.isUploadingAvatar,
    required this.onAvatarTap,
    required this.logoutButton,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final displayName = profile.fullName.isNotEmpty
        ? profile.fullName
        : l10n.navProfile;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ProfileAvatar(
                pictureUrl: profile.pictureUrl,
                cacheBustVersion: avatarCacheVersion,
                initials: profile.initials,
                diameter: 76.0,
                isUploading: isUploadingAvatar,
                onEditTap: onAvatarTap,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (profile.title != null &&
                        profile.title!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        profile.title!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (profile.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '\u2066${profile.email}\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    AppStatusBadge(
                      label: '${l10n.roleLabel}: $role',
                      icon: AppIcons.verified,
                      variant: AppStatusBadgeVariant.neutral,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          logoutButton,
        ],
      ),
    );
  }
}

class _PersonalInfoCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEditTap;

  const _PersonalInfoCard({required this.profile, required this.onEditTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final dobText = profile.dateOfBirth != null
        ? '\u2066${CountryDialConstants.formatIsoDate(profile.dateOfBirth!)}\u2069'
        : l10n.notSetLabel;
    final phoneText =
        (profile.phoneNumber != null && profile.phoneNumber!.trim().isNotEmpty)
        ? '\u2066${profile.phoneNumber!.trim()}\u2069'
        : l10n.notSetLabel;
    final countryText =
        (profile.country != null && profile.country!.trim().isNotEmpty)
        ? profile.country!.trim()
        : l10n.notSetLabel;
    final titleText =
        (profile.title != null && profile.title!.trim().isNotEmpty)
        ? profile.title!.trim()
        : l10n.notSetLabel;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                AppIcons.profileFill,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.personalInfoSectionTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('profile_edit_button'),
                onPressed: onEditTap,
                icon: const Icon(AppIcons.edit, size: 16),
                label: Text(l10n.editProfileAction),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: AppIcons.badge,
            label: l10n.titleLabel,
            value: titleText,
            isPlaceholder:
                profile.title == null || profile.title!.trim().isEmpty,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.phone,
            label: l10n.phoneLabel,
            value: phoneText,
            isPlaceholder:
                profile.phoneNumber == null ||
                profile.phoneNumber!.trim().isEmpty,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.calendarFill,
            label: l10n.dateOfBirthLabel,
            value: dobText,
            isPlaceholder: profile.dateOfBirth == null,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.public,
            label: l10n.countryLabel,
            value: countryText,
            isPlaceholder:
                profile.country == null || profile.country!.trim().isEmpty,
          ),
        ],
      ),
    );
  }
}

class _ProfileRowIconBadge extends StatelessWidget {
  final IconData icon;

  const _ProfileRowIconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: isDark ? 0.55 : 0.72,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isPlaceholder;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _ProfileRowIconBadge(icon: icon),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isPlaceholder
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountSecurityCard extends StatelessWidget {
  final String email;
  final VoidCallback onChangeEmailTap;
  final VoidCallback onChangePasswordTap;

  const _AccountSecurityCard({
    required this.email,
    required this.onChangeEmailTap,
    required this.onChangePasswordTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(AppIcons.shield, size: 20, color: theme.colorScheme.primary),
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
          _SecurityActionTile(
            key: const Key('profile_change_email_tile'),
            icon: AppIcons.email,
            title: l10n.changeEmailTitle,
            subtitle: email.isNotEmpty
                ? '\u2066$email\u2069'
                : l10n.changeEmailSubtitle,
            subtitleMaxLines: 1,
            onTap: onChangeEmailTap,
          ),
          const Divider(height: 1),
          _SecurityActionTile(
            key: const Key('profile_change_password_tile'),
            icon: AppIcons.lock,
            title: l10n.changePasswordTitle,
            subtitle: l10n.changePasswordSubtitle,
            subtitleMaxLines: 2,
            onTap: onChangePasswordTap,
          ),
        ],
      ),
    );
  }
}

class _SecurityActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int subtitleMaxLines;
  final VoidCallback onTap;

  const _SecurityActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.subtitleMaxLines,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _ProfileRowIconBadge(icon: icon),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: subtitleMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              AppIcons.chevronForward,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProfileErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppLayout.bottomShellClearance(context),
          ),
          child: AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.statusError,
                  size: 40,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.profileLoadErrorTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppActionButton(
                  label: l10n.retry,
                  icon: AppIcons.refresh,
                  height: 48.0,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
