import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_user_avatar.dart';

/// Circular user avatar with a 0ms colored initials silhouette underneath,
/// DPR-bounded network image decoding, and an optional camera edit badge.
class ProfileAvatar extends StatelessWidget {
  final String? pictureUrl;
  final String? cacheBustVersion;
  final String initials;
  final double diameter;
  final bool isUploading;
  final VoidCallback? onEditTap;
  final MediaUrlResolver? mediaUrlResolver;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.pictureUrl,
    this.cacheBustVersion,
    this.diameter = 84.0,
    this.isUploading = false,
    this.onEditTap,
    this.mediaUrlResolver,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final avatarBody = Stack(
      alignment: Alignment.center,
      children: [
        AppUserAvatar(
          initials: initials,
          pictureUrl: pictureUrl,
          cacheBustVersion: cacheBustVersion,
          diameter: diameter,
          mediaUrlResolver: mediaUrlResolver,
          borderWidth: 1.5,
        ),
        if (isUploading)
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
      ],
    );

    if (onEditTap == null) {
      return SizedBox(width: diameter, height: diameter, child: avatarBody);
    }

    return Semantics(
      button: true,
      label: context.l10n.changeAvatarTooltip,
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            IgnorePointer(
              ignoring: isUploading,
              child: InkWell(
                onTap: onEditTap,
                customBorder: const CircleBorder(),
                child: avatarBody,
              ),
            ),
            PositionedDirectional(
              end: -2,
              bottom: -2,
              child: IgnorePointer(
                ignoring: isUploading,
                child: Material(
                  color: theme.colorScheme.primary,
                  shape: CircleBorder(
                    side: BorderSide(color: theme.cardColor, width: 2.0),
                  ),
                  elevation: 2,
                  child: InkWell(
                    key: const Key('profile_avatar_edit_badge'),
                    onTap: onEditTap,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: Icon(
                        AppIcons.camera,
                        size: 16,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
