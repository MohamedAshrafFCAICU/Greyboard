import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Hero icon badge displayed above focused action, security, verification,
/// and confirmation screen headings.
///
/// Defaults to a monochrome `52x52` bordered rounded square; use
/// [AppHeaderBadge.success] or [AppHeaderBadge.solidCircle] for `56x56`
/// solid circular celebration/confirmation badges matching `AppDialog`.
class AppHeaderBadge extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? backgroundColor;
  final bool solidCircle;

  const AppHeaderBadge({
    required this.icon,
    this.iconColor,
    this.backgroundColor,
    this.solidCircle = false,
    super.key,
  });

  const AppHeaderBadge.solidCircle({
    required this.icon,
    this.backgroundColor,
    this.iconColor,
    super.key,
  }) : solidCircle = true;

  const AppHeaderBadge.success({super.key})
    : icon = AppIcons.check,
      iconColor = Colors.white,
      backgroundColor = AppColors.success,
      solidCircle = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (solidCircle) {
      return Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: backgroundColor ?? AppColors.success,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 28, color: iconColor ?? Colors.white),
        ),
      );
    }

    return Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color:
              backgroundColor ??
              (theme.isOled ? AppColors.oledSurface : theme.cardColor),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd + 2),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.75),
            width: 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 24,
          color: iconColor ?? theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}
