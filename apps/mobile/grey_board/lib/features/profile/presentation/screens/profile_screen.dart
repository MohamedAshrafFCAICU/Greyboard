import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/account_security_card.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/settings/preferences_section_group.dart';
import '../../domain/entities/avatar_upload_input.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/avatar_action_sheet.dart';
import '../widgets/components/profile_desktop_layout.dart';
import '../widgets/components/profile_mobile_layout.dart';
import '../widgets/components/profile_tablet_layout.dart';
import '../widgets/personal_info_card.dart';
import '../widgets/profile_editor_sheet.dart';
import '../widgets/profile_error_view.dart';
import '../widgets/profile_identity_card.dart';
import '../widgets/profile_skeleton.dart';

typedef AvatarPickerCallback = Future<AvatarUploadInput?> Function(
  ImageSource source,
);

class ProfileScreen extends StatefulWidget {
  final AvatarPickerCallback? pickAvatarImage;
  final ISessionController? sessionController;
  final MediaUrlResolver? mediaUrlResolver;

  const ProfileScreen({
    super.key,
    this.pickAvatarImage,
    this.sessionController,
    this.mediaUrlResolver,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileBloc _profileBloc;
  late final MediaUrlResolver _mediaUrlResolver;
  ISessionController? _sessionController;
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

    _sessionController =
        widget.sessionController ??
        (sl.isRegistered<ISessionController>()
            ? sl<ISessionController>()
            : null);
    _mediaUrlResolver =
        widget.mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());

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

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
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

  Future<void> _confirmLogout(BuildContext context) async {
    final session = _sessionController;
    if (session == null) return;
    await AppDialog.confirmLogout(context, onConfirmed: session.requestLogout);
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
    final session = _sessionController;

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
              l10n.mediaInputErrorMessage(state.mediaErrorCode!),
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
          if (!state.hasProfile &&
              (state.status == ProfileStatus.initial ||
                  state.status == ProfileStatus.loading)) {
            return const ProfileSkeleton();
          }

          if (!state.hasProfile && state.status == ProfileStatus.error) {
            return ProfileErrorView(
              message: state.actionError ?? l10n.unexpectedError,
              onRetry: () => _profileBloc.add(
                const ProfileLoadRequested(forceRefresh: true),
              ),
            );
          }

          final profile = state.profile!;

          Widget buildWithSession(SessionOverview overview) {
            final logoutButton = AppActionButton(
              key: const Key('profile_identity_logout_button'),
              label: l10n.logout,
              icon: AppIcons.logout,
              variant: AppButtonVariant.tonalDanger,
              height: 44.0,
              isLoading: overview.isLoggingOut,
              onPressed: overview.isLoggingOut
                  ? null
                  : () => _confirmLogout(context),
            );

            final identityCard = ProfileIdentityCard(
              profile: profile,
              role: overview.role,
              avatarCacheVersion: state.avatarCacheVersion,
              isUploadingAvatar: state.isUploadingAvatar,
              mediaUrlResolver: _mediaUrlResolver,
              onAvatarTap: () => showAvatarActionSheet(
                context,
                profile: profile,
                onPickSource: _pickAndUploadAvatar,
                onRemovePhoto: () => _confirmRemoveAvatar(context),
              ),
              logoutButton: logoutButton,
            );

            final personalInfoCard = PersonalInfoCard(
              profile: profile,
              onEditTap: () =>
                  ProfileEditorSheet.show(context, profile: profile),
            );

            final securityCard = AccountSecurityCard(
              changeEmailTileKey: const Key('profile_change_email_tile'),
              changePasswordTileKey: const Key('profile_change_password_tile'),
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
          }

          if (session == null) {
            return buildWithSession(SessionOverview.empty);
          }

          return StreamBuilder<SessionOverview>(
            initialData: session.current,
            stream: session.stream,
            builder: (_, snapshot) =>
                buildWithSession(snapshot.data ?? SessionOverview.empty),
          );
        },
      ),
    );
  }
}
