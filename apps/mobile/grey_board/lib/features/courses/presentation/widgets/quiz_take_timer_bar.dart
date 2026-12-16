import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../utils/quiz_ui_helper.dart';

/// Wall-clock quiz countdown & progress strip pinned above questions.
class QuizTakeTimerBar extends StatelessWidget {
  final int remainingSeconds;
  final DateTime? endAtUtc;
  final int answeredCount;
  final int totalQuestions;

  const QuizTakeTimerBar({
    super.key,
    required this.remainingSeconds,
    this.endAtUtc,
    required this.answeredCount,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isUrgent = remainingSeconds > 0 && remainingSeconds <= 60;
    final accent = isUrgent
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final bg = isUrgent
        ? theme.colorScheme.errorContainer.withValues(alpha: 0.42)
        : theme.colorScheme.surfaceContainerLowest;
    final border = isUrgent
        ? theme.colorScheme.error.withValues(alpha: 0.5)
        : theme.colorScheme.outlineVariant;

    return Container(
      key: const Key('quiz_take_timer_bar'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(AppIcons.timer, size: 18, color: accent),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.classworkQuizTimeRemainingLabel(
                    QuizUiHelper.formatCountdown(remainingSeconds),
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (endAtUtc != null)
                  Text(
                    l10n.classworkQuizEndsAtLabel(
                      QuizUiHelper.formatEndTime(endAtUtc!, locale),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.classworkQuizAnsweredProgress(answeredCount, totalQuestions),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
