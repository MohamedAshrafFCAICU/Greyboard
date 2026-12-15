import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';

/// Descriptor for a single action item inside [AppPopupMenu].
class AppPopupMenuItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final bool isDestructive;
  final bool enabled;
  final Key? itemKey;

  const AppPopupMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.isDestructive = false,
    this.enabled = true,
    this.itemKey,
  });
}

/// Reusable theme-adaptive popup action menu (`Light` / `OLED` / Signature)
/// with rounded `AppSpacing.radiusMd` corners, 1px card border, RTL-aware
/// leading `AppIcons.*`, and destructive red tinting.
class AppPopupMenu<T> extends StatelessWidget {
  final List<AppPopupMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final String? tooltip;
  final Widget? child;
  final IconData triggerIcon;
  final double triggerHeight;
  final Offset offset;
  final bool showTriggerBackground;

  const AppPopupMenu({
    super.key,
    required this.items,
    required this.onSelected,
    this.tooltip,
    this.child,
    this.triggerIcon = AppIcons.moreVert,
    this.triggerHeight = 38,
    this.offset = const Offset(0, 42),
    this.showTriggerBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOled = theme.scaffoldBackgroundColor == AppColors.oledBackground;

    final menuBg = isOled
        ? AppColors.oledCard
        : (isDark ? theme.cardColor : AppColors.lightCard);
    final triggerBg = isOled
        ? AppColors.oledSurface
        : (isDark
              ? theme.colorScheme.surfaceContainerHighest
              : AppColors.lightInputFill);
    final borderColor = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);
    final primaryTextColor = isOled
        ? AppColors.oledTextPrimary
        : (isDark ? theme.colorScheme.onSurface : AppColors.lightTextPrimary);

    final Widget? resolvedChild =
        child ??
        (showTriggerBackground
            ? Container(
                height: triggerHeight,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: triggerBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: borderColor),
                ),
                child: Icon(triggerIcon, size: 18, color: primaryTextColor),
              )
            : null);

    return PopupMenuButton<T>(
      tooltip: tooltip ?? '',
      onSelected: onSelected,
      offset: offset,
      color: menuBg,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 8 : 6,
      shadowColor: Colors.black.withValues(
        alpha: isOled ? 0.60 : (isDark ? 0.35 : 0.12),
      ),
      menuPadding: const EdgeInsets.symmetric(vertical: 6),
      constraints: const BoxConstraints(minWidth: 168, maxWidth: 240),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(color: borderColor, width: 1.0),
      ),
      itemBuilder: (ctx) => [
        for (final item in items)
          PopupMenuItem<T>(
            key: item.itemKey,
            value: item.value,
            enabled: item.enabled,
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.icon != null) ...[
                  Icon(
                    item.icon,
                    size: 18,
                    color: item.isDestructive
                        ? AppColors.errorRed
                        : primaryTextColor,
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: item.isDestructive
                          ? AppColors.errorRed
                          : primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      icon: resolvedChild == null
          ? Icon(triggerIcon, size: 22, color: primaryTextColor)
          : null,
      child: resolvedChild,
    );
  }
}
