import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import 'app_header_badge.dart';
import 'skeleton_loader.dart';

/// Structured monochrome status-loading view replacing bare
/// `CircularProgressIndicator` placeholders on focused verification/profile
/// gating screens.
class AppLoadingStatusView extends StatelessWidget {
  final String message;
  final IconData icon;

  const AppLoadingStatusView({
    super.key,
    required this.message,
    this.icon = AppIcons.verified,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trackColor = theme.isOled
        ? AppColors.oledBorder
        : theme.dividerColor.withValues(alpha: 0.65);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeaderBadge(icon: icon),
          const SizedBox(height: AppSpacing.lg),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: trackColor,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const SkeletonLoader(
            child: Column(
              children: [
                SkeletonBone(width: 180, height: 10),
                SizedBox(height: AppSpacing.xs),
                SkeletonBone(width: 130, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
