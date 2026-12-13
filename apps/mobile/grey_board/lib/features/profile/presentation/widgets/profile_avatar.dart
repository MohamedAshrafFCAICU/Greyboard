import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';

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
    final isDark = theme.brightness == Brightness.dark;
    final resolver =
        mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());

    final resolvedUrl = resolver.resolve(
      pictureUrl,
      cacheBustVersion: cacheBustVersion,
    );
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (diameter * dpr).round().clamp(48, 512);

    final silhouetteBg = theme.colorScheme.primary.withValues(
      alpha: isDark ? 0.22 : 0.12,
    );

    final silhouette = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: silhouetteBg,
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: diameter * 0.34,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            )
          : Icon(
              AppIcons.profileFill,
              size: diameter * 0.48,
              color: theme.colorScheme.primary,
            ),
    );

    final avatarBody = Stack(
      alignment: Alignment.center,
      children: [
        silhouette,
        if (resolvedUrl != null)
          ClipOval(
            child: Image.network(
              resolvedUrl,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              cacheWidth: decodePx,
              cacheHeight: decodePx,
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: child,
                );
              },
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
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
