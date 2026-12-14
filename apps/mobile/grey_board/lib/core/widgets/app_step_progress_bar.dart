import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Animated segmented multi-step progress indicator with step count label and
/// step title.
class AppStepProgressBar extends StatelessWidget {
  /// Zero-based active step index (`0 .. totalSteps - 1`).
  final int currentStep;
  final int totalSteps;
  final String stepText;
  final String stepTitle;

  const AppStepProgressBar({
    super.key,
    required this.currentStep,
    this.totalSteps = 2,
    required this.stepText,
    required this.stepTitle,
  }) : assert(totalSteps >= 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final trackColor = theme.isOled
        ? AppColors.oledBorder
        : theme.dividerColor.withValues(alpha: 0.8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (int i = 0; i < totalSteps; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= currentStep ? activeColor : trackColor,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Row(
          children: [
            Text(
              stepText,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '•',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                stepTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.0,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
