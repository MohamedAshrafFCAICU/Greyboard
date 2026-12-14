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
        fg = isDark ? const Color(0xFF4ADE80) : const Color(0xFF166534);
        bg = isDark
            ? const Color(0xFF4ADE80).withValues(alpha: 0.14)
            : AppColors.successLight;
        border = isDark
            ? const Color(0xFF4ADE80).withValues(alpha: 0.30)
            : AppColors.success.withValues(alpha: 0.30);
        break;
      case AppStatusBadgeVariant.danger:
        fg = isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
        bg = isDark
            ? const Color(0xFFF87171).withValues(alpha: 0.14)
            : AppColors.dangerLight;
        border = isDark
            ? const Color(0xFFF87171).withValues(alpha: 0.30)
            : AppColors.danger.withValues(alpha: 0.30);
        break;
      case AppStatusBadgeVariant.warning:
        fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E);
        bg = isDark
            ? const Color(0xFFFBBF24).withValues(alpha: 0.14)
            : AppColors.warningLight;
        border = isDark
            ? const Color(0xFFFBBF24).withValues(alpha: 0.30)
            : AppColors.warning.withValues(alpha: 0.30);
        break;
      case AppStatusBadgeVariant.info:
        fg = isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F1117);
        bg = isDark
            ? theme.colorScheme.surfaceContainerHighest
            : const Color(0xFFEAECEF);
        border = isDark ? const Color(0xFF3F3F46) : const Color(0xFFD4D7DD);
        break;
      case AppStatusBadgeVariant.gold:
        fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
        bg = isDark
            ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
            : const Color(0xFFFEF3C7);
        border = const Color(0xFFF59E0B)
            .withValues(alpha: isDark ? 0.40 : 0.45);
        break;
      case AppStatusBadgeVariant.neutral:
        fg = isDark ? const Color(0xFFD4D4D8) : const Color(0xFF52525B);
        bg = isDark
            ? theme.colorScheme.surfaceContainerHighest
            : const Color(0xFFF4F4F5);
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
