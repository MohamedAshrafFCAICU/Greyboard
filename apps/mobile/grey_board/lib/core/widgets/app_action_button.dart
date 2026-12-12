import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, outline, danger }

typedef AppActionButtonVariant = AppButtonVariant;

/// Reusable action button supporting primary forest teal, secondary, outline,
/// danger variants, loading state, and contrast estimation (GraphSphere upgrade).
class AppActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final AppButtonVariant variant;
  final bool isLoading;
  final String? loadingLabel;
  final IconData? icon;
  final Widget? leadingIcon;
  final bool isFullWidth;
  final double height;
  final double borderRadius;
  final Color? color;
  final EdgeInsets? padding;
  final double? fontSize;
  final TextStyle? textStyle;

  const AppActionButton({
    super.key,
    String? label,
    String? text,
    VoidCallback? onPressed,
    VoidCallback? onTap,
    this.onLongPress,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.loadingLabel,
    this.icon,
    this.leadingIcon,
    this.isFullWidth = true,
    this.height = 48.0,
    this.borderRadius = AppSpacing.radiusMd,
    this.color,
    this.padding,
    this.fontSize,
    this.textStyle,
  }) : label = label ?? text ?? '',
       onPressed = onPressed ?? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Base variant colors
    final (variantBg, variantFg, variantBorder) = switch (variant) {
      AppButtonVariant.primary => (
        color ?? AppColors.primary,
        Colors.white,
        Colors.transparent,
      ),
      AppButtonVariant.secondary => (
        color ?? theme.colorScheme.secondaryContainer,
        theme.colorScheme.onSecondaryContainer,
        theme.colorScheme.secondary.withValues(alpha: 0.30),
      ),
      AppButtonVariant.outline => (
        Colors.transparent,
        color ?? (isDark ? AppColors.oledTextPrimary : AppColors.primary),
        isDark ? theme.colorScheme.outline : AppColors.lightBorder,
      ),
      AppButtonVariant.danger => (
        color ?? AppColors.danger,
        Colors.white,
        Colors.transparent,
      ),
    };

    final isFilled = variant != AppButtonVariant.outline;
    final containerColor = isFilled ? variantBg : Colors.transparent;

    // Use contrast estimation if custom color or filled container is provided
    final contentColor = isFilled
        ? (color != null
              ? (ThemeData.estimateBrightnessForColor(containerColor) ==
                        Brightness.dark
                    ? Colors.white
                    : Colors.black)
              : variantFg)
        : variantFg;

    final isEnabled = onPressed != null && !isLoading;

    final Widget leading =
        leadingIcon ??
        (icon != null ? Icon(icon, size: 18, color: contentColor) : null) ??
        const SizedBox.shrink();

    final hasLeading = leadingIcon != null || icon != null;

    final Widget content = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(contentColor),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              loadingLabel ?? label,
              overflow: TextOverflow.ellipsis,
              style:
                  textStyle ??
                  TextStyle(
                    color: contentColor,
                    fontSize: fontSize ?? 15.0,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ] else ...[
          if (hasLeading) ...[leading, const SizedBox(width: AppSpacing.sm)],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style:
                  textStyle ??
                  TextStyle(
                    color: contentColor,
                    fontSize: fontSize ?? 15.0,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ],
    );

    return SizedBox(
      height: height,
      width: isFullWidth ? double.infinity : null,
      child: Material(
        color: isEnabled
            ? containerColor
            : containerColor.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: isEnabled ? onPressed : null,
          onLongPress: isEnabled ? onLongPress : null,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Container(
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: isEnabled
                    ? variantBorder
                    : variantBorder.withValues(alpha: 0.4),
                width: 1.0,
              ),
            ),
            alignment: Alignment.center,
            child: content,
          ),
        ),
      ),
    );
  }
}
