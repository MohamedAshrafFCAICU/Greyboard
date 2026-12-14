import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/user_profile.dart';
import 'profile_avatar.dart';

/// Identity summary card displaying user avatar, full name, title, email,
/// role badge, and the embedded logout action button.
class ProfileIdentityCard extends StatelessWidget {
  final UserProfile profile;
  final String role;
  final String? avatarCacheVersion;
  final bool isUploadingAvatar;
  final MediaUrlResolver? mediaUrlResolver;
  final VoidCallback onAvatarTap;
  final Widget logoutButton;

  const ProfileIdentityCard({
    super.key,
    required this.profile,
    required this.role,
    required this.avatarCacheVersion,
    required this.isUploadingAvatar,
    this.mediaUrlResolver,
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
                mediaUrlResolver: mediaUrlResolver,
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
