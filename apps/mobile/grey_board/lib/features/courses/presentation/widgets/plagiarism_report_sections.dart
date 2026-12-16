import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../utils/classwork_ui_helper.dart';
import '../utils/plagiarism_report_parser.dart';

/// Monochrome risk bar and parsed structured sections for [PlagiarismReportSheet].
class PlagiarismRiskGaugeCard extends StatelessWidget {
  final double rawRiskScore;
  final String category;
  final double rawConfidence;

  const PlagiarismRiskGaugeCard({
    super.key,
    required this.rawRiskScore,
    required this.category,
    required this.rawConfidence,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final riskPct = PlagiarismReportParser.normalizeRatioScore(rawRiskScore);
    final confPct = PlagiarismReportParser.normalizeRatioScore(rawConfidence);
    final isHigh = riskPct >= 70;
    final barColor = isHigh
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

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
              Text(
                l10n.classworkRiskScoreOutOf100(
                  ClassworkUiHelper.formatNumericValue(riskPct),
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
              value: (riskPct / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: l10n.classworkCategoryLabel,
                  value: category.isEmpty ? '—' : category,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _MetricTile(
                  label: l10n.classworkConfidenceLabel,
                  value: l10n.classworkPercentValue(
                    ClassworkUiHelper.formatNumericValue(confPct),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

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
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Renders parsed single-file or archive plagiarism findings cleanly.
class PlagiarismParsedAnalysisView extends StatelessWidget {
  final ParsedPlagiarismReport parsed;

  const PlagiarismParsedAnalysisView({super.key, required this.parsed});

  String _riskLabel(PlagiarismRiskLevel level, BuildContext context) {
    final l10n = context.l10n;
    return switch (level) {
      PlagiarismRiskLevel.critical => l10n.classworkRiskCritical,
      PlagiarismRiskLevel.high => l10n.classworkRiskHigh,
      PlagiarismRiskLevel.medium => l10n.classworkRiskMedium,
      PlagiarismRiskLevel.low => l10n.classworkRiskLow,
      PlagiarismRiskLevel.unknown => '—',
    };
  }

  AppStatusBadgeVariant _riskVariant(PlagiarismRiskLevel level) =>
      switch (level) {
        PlagiarismRiskLevel.critical ||
        PlagiarismRiskLevel.high => AppStatusBadgeVariant.danger,
        PlagiarismRiskLevel.medium => AppStatusBadgeVariant.warning,
        PlagiarismRiskLevel.low => AppStatusBadgeVariant.success,
        PlagiarismRiskLevel.unknown => AppStatusBadgeVariant.neutral,
      };

  String _verdictLabel(PlagiarismVerdict verdict, BuildContext context) {
    final l10n = context.l10n;
    return switch (verdict) {
      PlagiarismVerdict.suspicious => l10n.classworkVerdictSuspicious,
      PlagiarismVerdict.flagged => l10n.classworkVerdictFlagged,
      PlagiarismVerdict.clear => l10n.classworkVerdictClear,
      PlagiarismVerdict.unknown => '—',
    };
  }

  String _detectorLabel(String detector, BuildContext context) {
    final l10n = context.l10n;
    return switch (detector.toLowerCase()) {
      'syntax' => l10n.classworkDetectorSyntax,
      'fingerprint' => l10n.classworkDetectorFingerprint,
      'semantic' => l10n.classworkDetectorSemantic,
      'structural' => l10n.classworkDetectorStructural,
      _ => detector,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpacing.xs + 2,
          runSpacing: AppSpacing.xs,
          children: [
            if (parsed.overallRiskLevel != PlagiarismRiskLevel.unknown)
              AppStatusBadge(
                label:
                    '${l10n.classworkOverallRiskLevelLabel}: ${_riskLabel(parsed.overallRiskLevel, context)}',
                variant: _riskVariant(parsed.overallRiskLevel),
              ),
            AppStatusBadge(
              label: parsed.isArchive && parsed.archiveSummary != null
                  ? l10n.classworkArchiveTypeLabel(
                      parsed.archiveSummary!.totalFilesAnalyzed,
                    )
                  : l10n.classworkSingleFileTypeLabel,
              variant: AppStatusBadgeVariant.neutral,
            ),
          ],
        ),
        if (parsed.isArchive && parsed.archiveSummary != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.classworkFilesAnalyzedSummary(
              parsed.archiveSummary!.totalFilesAnalyzed,
              parsed.archiveSummary!.totalFilesFlagged,
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (parsed.isArchive) ...[
          for (var i = 0; i < parsed.fileResults.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _ArchiveFileCard(
              fileResult: parsed.fileResults[i],
              riskLabel: _riskLabel(parsed.fileResults[i].riskLevel, context),
              riskVariant: _riskVariant(parsed.fileResults[i].riskLevel),
              verdictResolver: (v) => _verdictLabel(v, context),
            ),
          ],
        ] else if (parsed.matches.isEmpty)
          Text(
            l10n.classworkNoMatchesDetected,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else ...[
          Text(
            l10n.classworkMatchesFoundTitle(parsed.matches.length),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < parsed.matches.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _MatchCard(
              index: i + 1,
              match: parsed.matches[i],
              riskLabel: _riskLabel(parsed.matches[i].riskLevel, context),
              riskVariant: _riskVariant(parsed.matches[i].riskLevel),
              verdictLabel: _verdictLabel(parsed.matches[i].verdict, context),
              detectorResolver: (d) => _detectorLabel(d, context),
            ),
          ],
        ],
      ],
    );
  }
}

class _ArchiveFileCard extends StatelessWidget {
  final PlagiarismFileResult fileResult;
  final String riskLabel;
  final AppStatusBadgeVariant riskVariant;
  final String Function(PlagiarismVerdict) verdictResolver;

  const _ArchiveFileCard({
    required this.fileResult,
    required this.riskLabel,
    required this.riskVariant,
    required this.verdictResolver,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '\u2066${fileResult.filePath}\u2069',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppStatusBadge(label: riskLabel, variant: riskVariant),
            ],
          ),
          if (fileResult.matches.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            for (final m in fileResult.matches)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '• ${l10n.classworkPercentValue(ClassworkUiHelper.formatNumericValue(m.similarityPercent))} · ${verdictResolver(m.verdict)}${m.matchedFilePath != null ? ' · \u2066${m.matchedFilePath}\u2069' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final int index;
  final PlagiarismMatch match;
  final String riskLabel;
  final AppStatusBadgeVariant riskVariant;
  final String verdictLabel;
  final String Function(String) detectorResolver;

  const _MatchCard({
    required this.index,
    required this.match,
    required this.riskLabel,
    required this.riskVariant,
    required this.verdictLabel,
    required this.detectorResolver,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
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
                  '#\u2066$index\u2069 · $verdictLabel · ${l10n.classworkPercentValue(ClassworkUiHelper.formatNumericValue(match.similarityPercent))}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppStatusBadge(label: riskLabel, variant: riskVariant),
            ],
          ),
          if (match.matchedSubmissions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            Text(
              '${l10n.classworkMatchedWithLabel}: ${match.matchedSubmissions.map((m) => '\u2066${m.fileName}\u2069').join(', ')}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (match.detectorScores.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.classworkDetectorBreakdownTitle,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            for (final d in match.detectorScores)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        detectorResolver(d.detector),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    Text(
                      l10n.classworkPercentValue(
                        ClassworkUiHelper.formatNumericValue(
                          d.normalizedPercent,
                        ),
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
