import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Descriptor for a single segment inside [AppSegmentedTabs].
class AppSegmentedTabItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Key? buttonKey;

  const AppSegmentedTabItem({
    required this.value,
    required this.label,
    this.icon,
    this.buttonKey,
  });
}

/// Shared horizontal segmented control inheriting the global secondary
/// sky-blue accent (`colorScheme.secondaryContainer` / `onSecondaryContainer`
/// / `secondary`) across Light, Dark Gray, and OLED themes.
class AppSegmentedTabs<T> extends StatelessWidget {
  final T activeValue;
  final List<AppSegmentedTabItem<T>> items;
  final ValueChanged<T> onChanged;
  final double outerBorderRadius;
  final double segmentBorderRadius;
  final double minSegmentHeight;
  final bool scaleDownLongLabels;

  const AppSegmentedTabs({
    super.key,
    required this.activeValue,
    required this.items,
    required this.onChanged,
    this.outerBorderRadius = AppSpacing.radiusMd,
    this.segmentBorderRadius = AppSpacing.radiusSubtle,
    this.minSegmentHeight = 40.0,
    this.scaleDownLongLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOled = theme.scaffoldBackgroundColor == AppColors.oledBackground;
    final cardBg = isOled
        ? AppColors.oledCard
        : (isDark ? theme.cardColor : AppColors.lightSurface);
    final cardBorder = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);
    final inactiveText = isOled
        ? AppColors.oledTextSecondary
        : (isDark
              ? theme.colorScheme.onSurfaceVariant
              : AppColors.lightTextSecondary);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(outerBorderRadius),
        border: Border.all(color: cardBorder),
      ),
      padding: const EdgeInsets.all(4.0),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4.0),
            _SegmentTabButton(
              key: items[i].buttonKey,
              label: items[i].label,
              icon: items[i].icon,
              isSelected: items[i].value == activeValue,
              inactiveColor: inactiveText,
              borderRadius: segmentBorderRadius,
              minHeight: minSegmentHeight,
              scaleDownLongLabels: scaleDownLongLabels,
              onTap: () => onChanged(items[i].value),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentTabButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final Color inactiveColor;
  final double borderRadius;
  final double minHeight;
  final bool scaleDownLongLabels;
  final VoidCallback onTap;

  const _SegmentTabButton({
    super.key,
    required this.label,
    this.icon,
    required this.isSelected,
    required this.inactiveColor,
    required this.borderRadius,
    required this.minHeight,
    required this.scaleDownLongLabels,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selectedBg = colorScheme.secondaryContainer;
    final selectedFg = colorScheme.onSecondaryContainer;
    final selectedBorder = colorScheme.secondary.withValues(alpha: 0.28);

    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: theme.textTheme.labelMedium?.copyWith(
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        color: isSelected ? selectedFg : inactiveColor,
      ),
    );

    final Widget innerContent = icon == null
        ? (scaleDownLongLabels
              ? FittedBox(fit: BoxFit.scaleDown, child: labelWidget)
              : labelWidget)
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16.0,
                color: isSelected ? selectedFg : inactiveColor,
              ),
              const SizedBox(width: 6.0),
              Flexible(
                child: scaleDownLongLabels
                    ? FittedBox(fit: BoxFit.scaleDown, child: labelWidget)
                    : labelWidget,
              ),
            ],
          );

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: BoxConstraints(minHeight: minHeight),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: 8.0,
            ),
            decoration: BoxDecoration(
              color: isSelected ? selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: isSelected ? selectedBorder : Colors.transparent,
              ),
            ),
            child: innerContent,
          ),
        ),
      ),
    );
  }
}
