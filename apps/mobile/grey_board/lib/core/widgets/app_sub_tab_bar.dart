import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Descriptor for a single equal-width tab inside [AppSubTabBar].
class AppSubTabItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final int? count;
  final Key? buttonKey;

  const AppSubTabItem({
    required this.value,
    required this.label,
    this.icon,
    this.count,
    this.buttonKey,
  });
}

/// Unified modern borderless-track 2-tab pill switcher with full-width
/// `Expanded` segments, optional `\u2066count\u2069` badges, and
/// `220ms` `Curves.easeOutCubic` transitions.
class AppSubTabBar<T> extends StatelessWidget {
  final T activeValue;
  final List<AppSubTabItem<T>> items;
  final ValueChanged<T> onChanged;
  final double minHeight;

  const AppSubTabBar({
    super.key,
    required this.activeValue,
    required this.items,
    required this.onChanged,
    this.minHeight = 38.0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _SubTabPillButton(
              buttonKey: items[i].buttonKey,
              label: items[i].label,
              icon: items[i].icon,
              count: items[i].count,
              selected: items[i].value == activeValue,
              minHeight: minHeight,
              onTap: () => onChanged(items[i].value),
            ),
          ),
        ],
      ],
    );
  }
}

class _SubTabPillButton extends StatelessWidget {
  final Key? buttonKey;
  final String label;
  final IconData? icon;
  final int? count;
  final bool selected;
  final double minHeight;
  final VoidCallback onTap;

  const _SubTabPillButton({
    required this.buttonKey,
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.minHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final unselectedBg = isOled
        ? AppColors.oledCard
        : theme.colorScheme.surfaceContainerLow;
    final bg = selected ? theme.colorScheme.primary : unselectedBg;
    final fg = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurfaceVariant;
    final borderColor = selected
        ? theme.colorScheme.primary
        : (isOled ? AppColors.oledBorder : theme.dividerColor);
    final countBg = selected
        ? fg.withValues(alpha: 0.18)
        : theme.colorScheme.onSurface.withValues(alpha: 0.08);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: borderColor),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: AppSpacing.xs + 2),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: AppSpacing.xs + 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: countBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '\u2066$count\u2069',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
