import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../utils/media_url_resolver.dart';

/// Lightweight monochrome circular user avatar with a 0ms initials silhouette
/// underneath and DPR-bounded network image decoding.
///
/// Safe to share across features (`profile`, `courses`, etc.) without
/// cross-feature imports or `sl<T>()` lookups inside `build()`.
class AppUserAvatar extends StatelessWidget {
  final String? pictureUrl;
  final String? cacheBustVersion;
  final String initials;
  final double diameter;
  final MediaUrlResolver? mediaUrlResolver;
  final double borderWidth;

  const AppUserAvatar({
    super.key,
    required this.initials,
    this.pictureUrl,
    this.cacheBustVersion,
    this.diameter = 44.0,
    this.mediaUrlResolver,
    this.borderWidth = 1.2,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resolver = mediaUrlResolver ?? const MediaUrlResolver();

    final resolvedUrl = resolver.resolve(
      pictureUrl,
      cacheBustVersion: cacheBustVersion,
    );
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (diameter * dpr).round().clamp(48, 512);

    final silhouetteBg = theme.colorScheme.primary.withValues(
      alpha: isDark ? 0.22 : 0.12,
    );
    final trimmedInitials = initials.trim();

    final silhouette = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: silhouetteBg,
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.22),
          width: borderWidth,
        ),
      ),
      alignment: Alignment.center,
      child: trimmedInitials.isNotEmpty
          ? Text(
              trimmedInitials,
              maxLines: 1,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: diameter * 0.35,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
                height: 1.0,
              ),
            )
          : Icon(
              AppIcons.profileFill,
              size: diameter * 0.48,
              color: theme.colorScheme.primary,
            ),
    );

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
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
        ],
      ),
    );
  }
}
