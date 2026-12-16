import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_user_avatar.dart';
import '../../domain/entities/assignment_submission.dart';
import '../utils/classwork_ui_helper.dart';

/// Monochrome card representing a student's submission in [AssignmentSubmissionsScreen].
class SubmissionListCard extends StatelessWidget {
  final AssignmentSubmissionListItem item;
  final double? maxPoints;
  final bool canGrade;
  final bool showPlagiarismAction;
  final bool isBusy;
  final VoidCallback onOpenDetail;
  final VoidCallback? onOpenPlagiarism;

  const SubmissionListCard({
    super.key,
    required this.item,
    required this.maxPoints,
    required this.canGrade,
    required this.showPlagiarismAction,
    required this.isBusy,
    required this.onOpenDetail,
    this.onOpenPlagiarism,
  });

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    final formattedScore = item.isGraded
        ? (maxPoints != null
              ? l10n.classworkScoreFormat(
                  ClassworkUiHelper.formatNumericValue(item.grade!),
                  ClassworkUiHelper.formatNumericValue(maxPoints!),
                )
              : '\u2066${ClassworkUiHelper.formatNumericValue(item.grade!)}\u2069')
        : null;

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('submission_card_${item.submissionId}'),
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: onOpenDetail,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AppUserAvatar(
                        initials: _initialsFor(item.studentName),
                        diameter: 40.0,
                      ),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.studentName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.studentIdInCourse != null &&
                                      item.studentIdInCourse!.isNotEmpty
                                  ? '${l10n.classworkStudentIdLabel(item.studentIdInCourse!)} · \u2066${ClassworkUiHelper.formatDueDateTime(item.submissionDate, localeTag)}\u2069'
                                  : '\u2066${ClassworkUiHelper.formatDueDateTime(item.submissionDate, localeTag)}\u2069',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (formattedScore != null)
                        AppStatusBadge(
                          key: Key('submission_score_${item.submissionId}'),
                          label: formattedScore,
                          icon: AppIcons.grades,
                          variant: AppStatusBadgeVariant.info,
                        )
                      else if (canGrade)
                        AppActionButton(
                          key: Key('submission_grade_btn_${item.submissionId}'),
                          label: l10n.classworkGradeAction,
                          variant: AppButtonVariant.outline,
                          isFullWidth: false,
                          height: 34,
                          onPressed: onOpenDetail,
                        ),
                    ],
                  ),
                  if (item.isCheated || showPlagiarismAction) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs + 2,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        if (item.isCheated)
                          AppStatusBadge(
                            key: Key(
                              'submission_flagged_badge_${item.submissionId}',
                            ),
                            label: l10n.classworkFlaggedBadge,
                            icon: AppIcons.flag,
                            variant: AppStatusBadgeVariant.danger,
                          )
                        else
                          const SizedBox.shrink(),
                        if (showPlagiarismAction && onOpenPlagiarism != null)
                          TextButton.icon(
                            key: Key(
                              'submission_plagiarism_btn_${item.submissionId}',
                            ),
                            onPressed: onOpenPlagiarism,
                            icon: const Icon(AppIcons.plagiarism, size: 16),
                            label: Text(l10n.classworkPlagiarismReportAction),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
