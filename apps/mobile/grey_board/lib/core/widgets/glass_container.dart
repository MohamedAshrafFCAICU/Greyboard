import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/glass_theme.dart';

/// Frosted liquid glass container with BackdropFilter and specular highlight border.
///
/// Enforces Section 9.1 rule: specular highlight transitions to
/// `glass.highlight.withValues(alpha: 0)` — NEVER `Colors.transparent`.
class GlassContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final Color? tintOverride;
  final Color? borderOverride;
  final double? blurOverride;
  final VoidCallback? onTap;

  const GlassContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.borderRadius,
    this.tintOverride,
    this.borderOverride,
    this.blurOverride,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass =
        theme.extension<GlassTheme>() ??
        GlassTheme.fromScheme(theme.colorScheme);

    final radius = borderRadius ?? glass.radius;
    final blur = blurOverride ?? glass.blurSigma;
    final tint = tintOverride ?? glass.tint;
    final border = borderOverride ?? glass.border;

    Widget content = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border, width: 1.0),
            boxShadow: glass.shadow,
          ),
          child: Stack(
            children: [
              // Specular top highlight gradient (never Colors.transparent)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1.5,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        glass.highlight.withValues(alpha: 0),
                        glass.highlight,
                        glass.highlight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );

    if (onTap != null) {
      content = GestureDetector(onTap: onTap, child: content);
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }

    return content;
  }
}
