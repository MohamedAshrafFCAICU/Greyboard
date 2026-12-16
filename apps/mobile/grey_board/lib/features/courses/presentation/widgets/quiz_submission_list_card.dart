import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_user_avatar.dart';
import '../../domain/entities/quiz_submission.dart';
import '../utils/classwork_ui_helper.dart';

/// Monochrome card representing a student's quiz attempt in [QuizSubmissionsScreen].
class QuizSubmissionListCard extends StatelessWidget {
  final QuizSubmissionListItem item;
  final bool showProctoringAction;
  final bool isBusy;
  final VoidCallback onOpenDetail;
  final VoidCallback? onOpenProctoring;

  const QuizSubmissionListCard({
    super.key,
    required this.item,
    required this.showProctoringAction,
    required this.isBusy,
    required this.onOpenDetail,
    this.onOpenProctoring,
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

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('quiz_submission_card_${item.submissionId}'),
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
                        initials: _initialsFor(item.studentFullName),
                        diameter: 40.0,
                      ),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.studentFullName,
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
                                  ? '${l10n.classworkStudentIdLabel(item.studentIdInCourse!)} · \u2066${ClassworkUiHelper.formatDueDateTime(item.submissionDateTime, localeTag)}\u2069'
                                  : '\u2066${ClassworkUiHelper.formatDueDateTime(item.submissionDateTime, localeTag)}\u2069',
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
                      AppStatusBadge(
                        key: Key('quiz_submission_status_${item.submissionId}'),
                        label: item.isGraded
                            ? l10n.classworkQuizGradedStatusBadge
                            : l10n.classworkQuizPendingStatusBadge,
                        icon: item.isGraded
                            ? AppIcons.checkmarkCircle
                            : AppIcons.clock,
                        variant: item.isGraded
                            ? AppStatusBadgeVariant.success
                            : AppStatusBadgeVariant.neutral,
                      ),
                    ],
                  ),
                  if (showProctoringAction && onOpenProctoring != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        key: Key('quiz_proctoring_btn_${item.submissionId}'),
                        onPressed: onOpenProctoring,
                        icon: const Icon(AppIcons.videocam, size: 16),
                        label: Text(l10n.classworkQuizProctoringAction),
                      ),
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
