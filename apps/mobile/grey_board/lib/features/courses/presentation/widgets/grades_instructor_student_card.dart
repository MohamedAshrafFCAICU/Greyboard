import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_user_avatar.dart';
import '../../domain/entities/course_gradebook.dart';
import '../utils/grades_ui_helper.dart';

/// Expandable instructor card displaying a single student's summary and
/// individual grade item rows (`220ms` `Curves.easeOutCubic`).
class GradesInstructorStudentCard extends StatelessWidget {
  final StudentGradeRow student;
  final List<GradeItem> gradeItems;
  final double totalMaxPoints;
  final bool isExpanded;
  final bool canManage;
  final Set<String> busyKeys;
  final VoidCallback onToggleExpanded;
  final void Function(GradeItem item, double? currentScore) onEditItemScore;

  const GradesInstructorStudentCard({
    super.key,
    required this.student,
    required this.gradeItems,
    required this.totalMaxPoints,
    required this.isExpanded,
    required this.canManage,
    required this.busyKeys,
    required this.onToggleExpanded,
    required this.onEditItemScore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final pctLabel = l10n.gradesPercentageValue(
      GradesUiHelper.formatPercent(student.totalPercentage),
    );
    final totalLabel = l10n.gradesScoreRatio(
      GradesUiHelper.formatNumber(student.totalScore),
      GradesUiHelper.formatNumber(totalMaxPoints),
    );

    return AppContentCard(
      key: Key('grades_student_card_${student.studentUserId}'),
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            key: Key('grades_student_toggle_${student.studentUserId}'),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: gradeItems.isEmpty ? null : onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  AppUserAvatar(
                    initials: GradesUiHelper.initialsFor(student.fullName),
                    diameter: 40,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          student.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (student.studentIdInCourse != null &&
                                student.studentIdInCourse!.trim().isNotEmpty)
                              '\u2066${student.studentIdInCourse!.trim()}\u2069',
                            totalLabel,
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppStatusBadge(
                    label: pctLabel,
                    variant: GradesUiHelper.percentageVariant(
                      student.totalPercentage,
                    ),
                  ),
                  if (gradeItems.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.xs),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        AppIcons.chevronDown,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: isExpanded && gradeItems.isNotEmpty
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Divider(height: 1),
                        for (var i = 0; i < gradeItems.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, indent: 16, endIndent: 16),
                          _StudentGradeBreakdownRow(
                            studentUserId: student.studentUserId,
                            item: gradeItems[i],
                            score: student.scoreFor(gradeItems[i].gradeItemId),
                            canManage: canManage,
                            isBusy: busyKeys.contains(
                              '${student.studentUserId}::${gradeItems[i].gradeItemId}',
                            ),
                            onTap: () => onEditItemScore(
                              gradeItems[i],
                              student.scoreFor(gradeItems[i].gradeItemId),
                            ),
                          ),
                        ],
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentGradeBreakdownRow extends StatelessWidget {
  final String studentUserId;
  final GradeItem item;
  final double? score;
  final bool canManage;
  final bool isBusy;
  final VoidCallback onTap;

  const _StudentGradeBreakdownRow({
    required this.studentUserId,
    required this.item,
    required this.score,
    required this.canManage,
    required this.isBusy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final scoreText = score != null
        ? l10n.gradesScoreRatio(
            GradesUiHelper.formatNumber(score!),
            GradesUiHelper.formatNumber(item.totalPoints),
          )
        : l10n.gradesScoreRatio(
            '-',
            GradesUiHelper.formatNumber(item.totalPoints),
          );

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: InkWell(
          key: Key('grades_cell_${studentUserId}_${item.gradeItemId}'),
          onTap: canManage ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                Icon(
                  GradesUiHelper.iconForType(item.type),
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppStatusBadge(
                  label: scoreText,
                  variant: GradesUiHelper.scoreVariant(score, item.totalPoints),
                ),
                if (canManage) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    AppIcons.edit,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
