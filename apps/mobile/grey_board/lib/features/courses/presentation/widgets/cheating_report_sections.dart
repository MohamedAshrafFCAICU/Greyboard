import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../utils/cheating_report_parser.dart';
import '../utils/quiz_ui_helper.dart';

/// Monochrome risk score gauge for [CheatingReportSheet].
class CheatingRiskGaugeCard extends StatelessWidget {
  final double riskScore;

  const CheatingRiskGaugeCard({super.key, required this.riskScore});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final clamped = riskScore.isNaN || riskScore.isInfinite
        ? 0.0
        : riskScore.clamp(0.0, 100.0);
    final isHigh = clamped >= 70;
    final barColor = isHigh
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final riskBadge = clamped >= 70
        ? (l10n.classworkRiskHigh, AppStatusBadgeVariant.danger)
        : (clamped >= 40
              ? (l10n.classworkRiskMedium, AppStatusBadgeVariant.warning)
              : (l10n.classworkRiskLow, AppStatusBadgeVariant.success));

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.classworkRiskScoreLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppStatusBadge(label: riskBadge.$1, variant: riskBadge.$2),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                l10n.classworkRiskScoreOutOf100(
                  QuizUiHelper.formatNumericValue(clamped),
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: barColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (clamped / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Structured list of suspicious behaviors & detected objects.
class CheatingSignalsCard extends StatelessWidget {
  final List<CheatingBehaviorItem> behaviors;
  final List<CheatingDetectedObjectItem> detectedObjects;
  final ParsedCheatingReport? parsedReport;

  const CheatingSignalsCard({
    super.key,
    required this.behaviors,
    required this.detectedObjects,
    this.parsedReport,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final summary = parsedReport?.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (summary != null) ...[
          AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.classworkQuizAnalysisSummaryTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryTile(
                        label: l10n.classworkQuizTotalViolationsLabel,
                        value: '\u2066${summary.totalViolations}\u2069',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _SummaryTile(
                        label: l10n.classworkQuizFramesProcessedLabel,
                        value: '\u2066${summary.framesProcessed}\u2069',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.classworkQuizSuspiciousBehaviorTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (behaviors.isEmpty)
                Text(
                  l10n.classworkQuizNoSuspiciousBehavior,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    for (final b in behaviors)
                      AppStatusBadge(
                        label: b.count != null
                            ? '${b.label} · ${l10n.classworkQuizOccurrencesCount(b.count!)}'
                            : b.label,
                        icon: AppIcons.statusWarning,
                        variant: AppStatusBadgeVariant.warning,
                      ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.classworkQuizDetectedObjectsTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (detectedObjects.isEmpty)
                Text(
                  l10n.classworkQuizNoDetectedObjects,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    for (final obj in detectedObjects)
                      AppStatusBadge(
                        label: obj.formattedTime != null
                            ? '${obj.label} · \u2066${obj.formattedTime!}\u2069'
                            : (obj.count != null
                                  ? '${obj.label} · ${l10n.classworkQuizOccurrencesCount(obj.count!)}'
                                  : obj.label),
                        icon: AppIcons.flag,
                        variant: AppStatusBadgeVariant.danger,
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (parsedReport != null && parsedReport!.violations.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.classworkQuizViolationsTimelineTitle(
                    parsedReport!.violations.length,
                  ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < parsedReport!.violations.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.xs + 2),
                  _TimelineRow(event: parsedReport!.violations[i]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final CheatingTimelineEvent event;

  const _TimelineRow({required this.event});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          AppIcons.clock,
          size: 15,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.xs + 2),
        Expanded(
          child: Text(
            event.details != null
                ? '${event.label} · ${event.details}'
                : event.label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (event.timestamp != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            '\u2066${event.timestamp!}\u2069',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}
