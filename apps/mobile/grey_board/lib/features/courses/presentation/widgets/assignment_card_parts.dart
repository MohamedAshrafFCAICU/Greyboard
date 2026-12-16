import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../utils/announcement_ui_helper.dart';
import '../utils/classwork_ui_helper.dart';

/// Secondary assignment policies shown concisely inside an expanded [AssignmentCard].
class AssignmentExpandedPolicyLine extends StatelessWidget {
  final CourseAssignment assignment;

  const AssignmentExpandedPolicyLine({super.key, required this.assignment});

  @override
  Widget build(BuildContext context) {
    if (!assignment.allowLateSubmission && !assignment.checkPlagiarism) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final muted = theme.colorScheme.onSurfaceVariant;

    String? lateCaption;
    if (assignment.allowLateSubmission) {
      lateCaption =
          assignment.latePenaltyDurationDays != null &&
              assignment.latePenaltyPercentagePerDay != null
          ? l10n.classworkLatePenaltyDetailCaption(
              assignment.latePenaltyDurationDays!,
              ClassworkUiHelper.formatNumericValue(
                assignment.latePenaltyPercentagePerDay!,
              ),
            )
          : l10n.classworkLatePolicyCaption;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (lateCaption != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.clock, size: 14, color: muted),
                const SizedBox(width: 4),
                Text(
                  lateCaption,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
          if (assignment.checkPlagiarism)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.plagiarism, size: 14, color: muted),
                const SizedBox(width: 4),
                Text(
                  l10n.classworkPlagiarismBadge,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Flattened tonal attachment rows inside an expanded [AssignmentCard].
class AssignmentAttachmentsSection extends StatelessWidget {
  final CourseAssignment assignment;
  final bool isLoadingDetail;
  final ValueChanged<AssignmentAttachment> onOpenAttachment;

  const AssignmentAttachmentsSection({
    super.key,
    required this.assignment,
    required this.isLoadingDetail,
    required this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final attachments = assignment.attachments;

    if (isLoadingDetail && attachments == null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.classworkLoadingDetails,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (attachments == null || attachments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < attachments.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs),
            _AttachmentTonalStrip(
              attachment: attachments[i],
              onTap: () => onOpenAttachment(attachments[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttachmentTonalStrip extends StatelessWidget {
  final AssignmentAttachment attachment;
  final VoidCallback onTap;

  const _AttachmentTonalStrip({required this.attachment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = theme.isOled
        ? AppColors.oledCard
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.42);
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('assignment_attachment_${attachment.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                AnnouncementUiHelper.fileIcon(
                  attachment.fileExtension.isNotEmpty
                      ? attachment.fileExtension
                      : attachment.fileName,
                ),
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\u2066${attachment.fileName}\u2069',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      AnnouncementUiHelper.formatFileSize(attachment.fileSize),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.preview,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Student submission status + action footer inside an expanded [AssignmentCard].
class AssignmentStudentSubmissionStrip extends StatelessWidget {
  final CourseDetail course;
  final CourseAssignment assignment;
  final StudentAssignmentSubmission? submission;
  final bool isLoadingSubmission;
  final VoidCallback onSubmit;
  final VoidCallback onViewMySubmission;

  const AssignmentStudentSubmissionStrip({
    super.key,
    required this.course,
    required this.assignment,
    required this.submission,
    required this.isLoadingSubmission,
    required this.onSubmit,
    required this.onViewMySubmission,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final sub = submission;
    final hasSubmitted = sub != null && sub.isSubmitted;
    final canSubmit = ClassworkUiHelper.canSubmitAssignment(
      course,
      assignment,
      sub,
    );

    if (isLoadingSubmission && sub == null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.classworkLoadingDetails,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasSubmitted) ...[
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppStatusBadge(
                  label: l10n.classworkSubmittedBadge,
                  icon: AppIcons.checkmarkCircle,
                  variant: AppStatusBadgeVariant.success,
                ),
                if (sub.isLate)
                  AppStatusBadge(
                    label: sub.lateDurationMinutes != null
                        ? l10n.classworkLateMinutesBadge(
                            sub.lateDurationMinutes!,
                          )
                        : l10n.classworkLateBadge,
                    icon: AppIcons.clock,
                    variant: AppStatusBadgeVariant.warning,
                  ),
                if (sub.isGraded && sub.grade != null)
                  AppStatusBadge(
                    label: l10n.classworkPublishedGrade(
                      ClassworkUiHelper.formatNumericValue(sub.grade!),
                      ClassworkUiHelper.formatNumericValue(
                        assignment.maxPoints,
                      ),
                    ),
                    icon: AppIcons.grades,
                    variant: AppStatusBadgeVariant.info,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppActionButton(
              key: Key('assignment_view_submission_${assignment.id}'),
              label: l10n.classworkViewSubmissionAction,
              icon: AppIcons.assignmentTurnedIn,
              variant: AppButtonVariant.outline,
              onPressed: onViewMySubmission,
            ),
          ] else if (canSubmit) ...[
            AppActionButton(
              key: Key('assignment_submit_button_${assignment.id}'),
              label: l10n.classworkSubmitAction,
              icon: AppIcons.upload,
              onPressed: onSubmit,
            ),
          ] else if (!course.isArchived) ...[
            Row(
              children: [
                Icon(
                  AppIcons.lock,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.classworkSubmissionsClosedHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
