import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Semantic status badge variants.
enum AppStatusBadgeVariant { success, danger, warning, info, gold, neutral }

/// Generic status badge for displaying state indicators like open/closed, verified, under review.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    required this.label,
    super.key,
    this.icon,
    this.variant = AppStatusBadgeVariant.neutral,
    this.isFilled = true,
    this.borderRadius,
  });

  final String label;
  final IconData? icon;
  final AppStatusBadgeVariant variant;
  final bool isFilled;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color fg;
    Color bg;
    Color border;

    switch (variant) {
      case AppStatusBadgeVariant.success:
        fg = AppColors.success;
        bg = isDark
            ? AppColors.success.withValues(alpha: 0.15)
            : AppColors.successLight;
        border = AppColors.success.withValues(alpha: 0.3);
        break;
      case AppStatusBadgeVariant.danger:
        fg = AppColors.danger;
        bg = isDark
            ? AppColors.danger.withValues(alpha: 0.15)
            : AppColors.dangerLight;
        border = AppColors.danger.withValues(alpha: 0.3);
        break;
      case AppStatusBadgeVariant.warning:
        fg = AppColors.warning;
        bg = isDark
            ? AppColors.warning.withValues(alpha: 0.15)
            : AppColors.warningLight;
        border = AppColors.warning.withValues(alpha: 0.3);
        break;
      case AppStatusBadgeVariant.info:
        fg = AppColors.info;
        bg = isDark
            ? AppColors.info.withValues(alpha: 0.15)
            : AppColors.infoLight;
        border = AppColors.info.withValues(alpha: 0.3);
        break;
      case AppStatusBadgeVariant.gold:
        fg = Colors.amber.shade700;
        bg = Colors.amber.withValues(alpha: 0.15);
        border = Colors.amber.withValues(alpha: 0.4);
        break;
      case AppStatusBadgeVariant.neutral:
        fg = isDark
            ? theme.colorScheme.onSurfaceVariant
            : AppColors.lightTextSecondary;
        bg = isDark
            ? theme.colorScheme.surfaceContainerHighest
            : AppColors.lightInputFill;
        border = isDark ? theme.colorScheme.outline : AppColors.lightBorder;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3.0,
      ),
      decoration: BoxDecoration(
        color: isFilled ? bg : Colors.transparent,
        borderRadius: BorderRadius.circular(
          borderRadius ?? AppSpacing.radiusSm,
        ),
        border: Border.all(color: border, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
