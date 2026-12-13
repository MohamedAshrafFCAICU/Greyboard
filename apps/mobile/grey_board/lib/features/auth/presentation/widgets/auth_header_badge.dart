import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// GraphSphere-inspired centered monochrome bordered icon badge used above
/// secondary auth headings (Confirm Email, Forgot Password, Reset Password).
class AuthHeaderBadge extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;

  const AuthHeaderBadge({required this.icon, this.iconColor, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: theme.isOled ? AppColors.oledSurface : theme.cardColor,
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
