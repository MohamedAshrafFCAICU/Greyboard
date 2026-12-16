import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_gradebook.dart';
import '../utils/grades_ui_helper.dart';

enum GradeItemCardAction { editTotalPoints }

/// Expandable instructor card displaying a single gradebook column, stats,
/// total-points action, and per-student score rows (`220ms` `Curves.easeOutCubic`).
class GradesInstructorItemCard extends StatelessWidget {
  final GradeItem item;
  final List<StudentGradeRow> students;
  final bool isExpanded;
  final bool canManage;
  final Set<String> busyKeys;
  final VoidCallback onToggleExpanded;
  final VoidCallback onEditTotalPoints;
  final void Function(StudentGradeRow student, double? currentScore)
  onEditStudentScore;

  const GradesInstructorItemCard({
    super.key,
    required this.item,
    required this.students,
    required this.isExpanded,
    required this.canManage,
    required this.busyKeys,
    required this.onToggleExpanded,
    required this.onEditTotalPoints,
    required this.onEditStudentScore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isOled = theme.isOled;
    final isItemBusy = busyKeys.contains(item.gradeItemId);
    final stats = GradesSummaryStats.forItem(item, students);
    final iconBg = isOled
        ? AppColors.oledSurfaceElevated
        : theme.colorScheme.surfaceContainerHighest;

    return AnimatedOpacity(
      opacity: isItemBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isItemBusy,
        child: AppContentCard(
          key: Key('grades_item_card_${item.gradeItemId}'),
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                key: Key('grades_item_toggle_${item.gradeItemId}'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                onTap: students.isEmpty ? null : onToggleExpanded,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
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
                                  GradesUiHelper.localizedTypeLabel(
                                    item.type,
                                    l10n,
                                  ),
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
                                  l10n.gradesPointsSuffix(
                                    GradesUiHelper.formatNumber(
                                      item.totalPoints,
                                    ),
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (stats.gradedCount > 0) ...[
                                  Text(
                                    '•',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    l10n.gradesClassAverageLabel(
                                      GradesUiHelper.formatNumber(
                                        stats.averageScore,
                                      ),
                                      GradesUiHelper.formatNumber(
                                        item.totalPoints,
                                      ),
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AppStatusBadge(
                        label:
                            '\u2066${stats.gradedCount} / ${stats.totalCount}\u2069',
                        variant: AppStatusBadgeVariant.neutral,
                      ),
                      if (canManage)
                        AppPopupMenu<GradeItemCardAction>(
                          key: Key('grades_item_menu_${item.gradeItemId}'),
                          tooltip: l10n.gradesEditTotalPointsAction,
                          showTriggerBackground: false,
                          items: [
                            AppPopupMenuItem<GradeItemCardAction>(
                              itemKey: Key(
                                'grades_item_edit_points_${item.gradeItemId}',
                              ),
                              value: GradeItemCardAction.editTotalPoints,
                              label: l10n.gradesEditTotalPointsAction,
                              icon: AppIcons.edit,
                            ),
                          ],
                          onSelected: (_) => onEditTotalPoints(),
                        ),
                      if (students.isNotEmpty)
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
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.topCenter,
                child: ClipRect(
                  child: isExpanded && students.isNotEmpty
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Divider(height: 1),
                            for (var i = 0; i < students.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                              _ItemStudentScoreRow(
                                item: item,
                                student: students[i],
                                canManage: canManage,
                                isBusy: busyKeys.contains(
                                  '${students[i].studentUserId}::${item.gradeItemId}',
                                ),
                                onTap: () => onEditStudentScore(
                                  students[i],
                                  students[i].scoreFor(item.gradeItemId),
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
        ),
      ),
    );
  }
}

class _ItemStudentScoreRow extends StatelessWidget {
  final GradeItem item;
  final StudentGradeRow student;
  final bool canManage;
  final bool isBusy;
  final VoidCallback onTap;

  const _ItemStudentScoreRow({
    required this.item,
    required this.student,
    required this.canManage,
    required this.isBusy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final score = student.scoreFor(item.gradeItemId);
    final scoreText = score != null
        ? l10n.gradesScoreRatio(
            GradesUiHelper.formatNumber(score),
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
          key: Key(
            'grades_item_cell_${item.gradeItemId}_${student.studentUserId}',
          ),
          onTap: canManage ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        student.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (student.studentIdInCourse != null &&
                          student.studentIdInCourse!.trim().isNotEmpty)
                        Text(
                          '\u2066${student.studentIdInCourse!.trim()}\u2069',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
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
