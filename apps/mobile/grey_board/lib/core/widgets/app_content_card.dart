import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/glass_theme.dart';

/// Base content surface card implementing Stitch iOS / Liquid Glass styling.
class AppContentCard extends StatelessWidget {
  const AppContentCard({
    required this.child,
    super.key,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.onLongPress,
    this.isGlass = false,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadiusGeometry? borderRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool isGlass;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glass = theme.extension<GlassTheme>();

    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(AppSpacing.radiusLg);

    final effectiveBorderColor = borderColor ?? theme.dividerColor;

    final effectiveBgColor =
        color ?? (isGlass ? (glass?.tint ?? theme.cardColor) : theme.cardColor);

    final content = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: effectiveBgColor,
        shape: RoundedRectangleBorder(
          borderRadius: effectiveRadius,
          side: BorderSide(color: effectiveBorderColor, width: 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(AppSpacing.md),
            child: child,
          ),
        ),
      ),
    );

    return content;
  }
}
