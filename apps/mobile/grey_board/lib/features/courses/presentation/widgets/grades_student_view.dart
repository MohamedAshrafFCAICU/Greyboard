import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_gradebook.dart';
import '../utils/grades_ui_helper.dart';

/// Student-only Course Grades view showing an overall grade summary card
/// followed by categorized published grade items.
class GradesStudentView extends StatelessWidget {
  final CourseGradebookSnapshot snapshot;

  const GradesStudentView({super.key, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = snapshot.gradeItems;
    if (items.isEmpty) {
      return EmptyStateIndicator(
        key: const Key('grades_student_empty'),
        icon: AppIcons.grades,
        title: l10n.gradesEmptyStudentTitle,
        message: l10n.gradesEmptyStudentSubtitle,
      );
    }

    final row = snapshot.studentRow;
    final totalScore = row?.totalScore ?? 0.0;
    final totalMax = snapshot.totalMaxPoints;
    final totalPct = row?.totalPercentage ?? 0.0;
    final gradedCount = items
        .where((item) => row?.scoreFor(item.gradeItemId) != null)
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useGrid = constraints.maxWidth >= 600;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _StudentSummaryCard(
              totalScore: totalScore,
              totalMaxPoints: totalMax,
              totalPercentage: totalPct,
              gradedCount: gradedCount,
              totalCount: items.length,
            ),
            const SizedBox(height: AppSpacing.md),
            if (!useGrid)
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _StudentGradeItemCard(
                  item: items[i],
                  score: row?.scoreFor(items[i].gradeItemId),
                ),
              ]
            else
              _TwoColumnCardGrid(
                children: [
                  for (final item in items)
                    _StudentGradeItemCard(
                      item: item,
                      score: row?.scoreFor(item.gradeItemId),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _StudentSummaryCard extends StatelessWidget {
  final double totalScore;
  final double totalMaxPoints;
  final double totalPercentage;
  final int gradedCount;
  final int totalCount;

  const _StudentSummaryCard({
    required this.totalScore,
    required this.totalMaxPoints,
    required this.totalPercentage,
    required this.gradedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final scoreLabel = l10n.gradesScoreRatio(
      GradesUiHelper.formatNumber(totalScore),
      GradesUiHelper.formatNumber(totalMaxPoints),
    );
    final pctLabel = l10n.gradesPercentageValue(
      GradesUiHelper.formatPercent(totalPercentage),
    );

    return AppContentCard(
      key: const Key('grades_student_summary_card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(AppIcons.grades, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  l10n.gradesOverallSummaryTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppStatusBadge(
                label: pctLabel,
                variant: GradesUiHelper.percentageVariant(totalPercentage),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            scoreLabel,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.gradesGradedProgressLabel(gradedCount, totalCount),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentGradeItemCard extends StatelessWidget {
  final GradeItem item;
  final double? score;

  const _StudentGradeItemCard({required this.item, required this.score});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isOled = theme.isOled;
    final iconBg = isOled
        ? AppColors.oledSurfaceElevated
        : theme.colorScheme.surfaceContainerHighest;

    final badgeLabel = score != null
        ? l10n.gradesScoreRatio(
            GradesUiHelper.formatNumber(score!),
            GradesUiHelper.formatNumber(item.totalPoints),
          )
        : '-';
    final itemPct = score != null && item.totalPoints > 0
        ? l10n.gradesPercentageValue(
            GradesUiHelper.formatPercent((score! / item.totalPoints) * 100.0),
          )
        : l10n.gradesNotGradedLabel;

    return AppContentCard(
      key: Key('grades_student_item_${item.gradeItemId}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            alignment: Alignment.center,
            child: Icon(
              GradesUiHelper.iconForType(item.type),
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      GradesUiHelper.localizedTypeLabel(item.type, l10n),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '•',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      itemPct,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusBadge(
            label: badgeLabel,
            variant: GradesUiHelper.scoreVariant(score, item.totalPoints),
          ),
        ],
      ),
    );
  }
}

class _TwoColumnCardGrid extends StatelessWidget {
  final List<Widget> children;

  const _TwoColumnCardGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      final first = children[i];
      final second = i + 1 < children.length ? children[i + 1] : null;
      if (i > 0) rows.add(const SizedBox(height: AppSpacing.sm));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: second ?? const SizedBox.shrink()),
          ],
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}
