import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../utils/announcement_ui_helper.dart';
import '../utils/classwork_ui_helper.dart';

/// Modal bottom sheet displaying a student's own submission, published grade,
/// submitted files, and gated Delete-to-Resubmit action.
class MySubmissionSheet extends StatelessWidget {
  final CourseDetail course;
  final CourseAssignment assignment;
  final StudentAssignmentSubmission submission;
  final ClassworkBloc bloc;

  const MySubmissionSheet({
    super.key,
    required this.course,
    required this.assignment,
    required this.submission,
    required this.bloc,
  });

  static Future<void> showAndView(
    BuildContext context, {
    required CourseDetail course,
    required CourseAssignment assignment,
    required StudentAssignmentSubmission submission,
    required ClassworkBloc bloc,
  }) async {
    final l10n = context.l10n;
    final deleted = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkMySubmissionTitle,
      child: MySubmissionSheet(
        course: course,
        assignment: assignment,
        submission: submission,
        bloc: bloc,
      ),
    );
    if (deleted == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkSubmissionDeletedToast);
      bloc.add(const ClassworkFeedbackCleared());
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkDeleteSubmissionConfirmTitle,
      message: l10n.classworkDeleteSubmissionConfirmMessage,
      confirmLabel: l10n.classworkDeleteSubmissionAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(ClassworkDeleteMySubmissionRequested(assignment.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final canDelete = ClassworkUiHelper.canDeleteSubmission(
      course,
      assignment,
      submission,
    );

    return BlocProvider<ClassworkBloc>.value(
      value: bloc,
      child: BlocConsumer<ClassworkBloc, ClassworkState>(
        listenWhen: (prev, curr) =>
            prev.submissionDeleteSuccess != curr.submissionDeleteSuccess ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.actionTimestamp != curr.actionTimestamp,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          if (state.submissionDeleteSuccess) {
            Navigator.of(context).pop(true);
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(
              context,
              ClassworkUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            bloc.add(const ClassworkFeedbackCleared());
          }
        },
        builder: (context, state) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        assignment.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs + 2,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppStatusBadge(
                            label: l10n.classworkSubmittedBadge,
                            icon: AppIcons.checkmarkCircle,
                            variant: AppStatusBadgeVariant.success,
                          ),
                          if (submission.isLate)
                            AppStatusBadge(
                              label: submission.lateDurationMinutes != null
                                  ? l10n.classworkLateMinutesBadge(
                                      submission.lateDurationMinutes!,
                                    )
                                  : l10n.classworkLateBadge,
                              icon: AppIcons.clock,
                              variant: AppStatusBadgeVariant.warning,
                            ),
                          if (submission.isGraded && submission.grade != null)
                            AppStatusBadge(
                              label: l10n.classworkPublishedGrade(
                                ClassworkUiHelper.formatNumericValue(
                                  submission.grade!,
                                ),
                                ClassworkUiHelper.formatNumericValue(
                                  assignment.maxPoints,
                                ),
                              ),
                              icon: AppIcons.grades,
                              variant: AppStatusBadgeVariant.info,
                            )
                          else
                            AppStatusBadge(
                              label: l10n.classworkPendingGradeBadge,
                              variant: AppStatusBadgeVariant.neutral,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppContentCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _InfoRow(
                              label: l10n.classworkSubmittedOnLabel,
                              value:
                                  '\u2066${ClassworkUiHelper.formatDueDateTime(submission.createdOn, localeTag)}\u2069',
                            ),
                            if (submission.gradedAt != null) ...[
                              const Divider(height: AppSpacing.md),
                              _InfoRow(
                                label: l10n.classworkGradedAtLabel,
                                value:
                                    '\u2066${ClassworkUiHelper.formatDueDateTime(submission.gradedAt!, localeTag)}\u2069',
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (submission.attachments.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          l10n.classworkSubmittedFilesLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs + 2),
                        for (final att in submission.attachments) ...[
                          Container(
                            margin: const EdgeInsets.only(
                              bottom: AppSpacing.xs + 2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  AnnouncementUiHelper.fileIcon(
                                    att.fileExtension.isNotEmpty
                                        ? att.fileExtension
                                        : att.fileName,
                                  ),
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    '\u2066${att.fileName}\u2069',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  AnnouncementUiHelper.formatFileSize(
                                    att.fileSize,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: !canDelete
                    ? AppActionButton(
                        key: const Key('my_submission_close_button'),
                        label: l10n.close,
                        variant: AppButtonVariant.outline,
                        isFullWidth: true,
                        onPressed: state.isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                      )
                    : Row(
                        children: [
                          AppActionButton(
                            key: const Key('my_submission_close_button'),
                            label: l10n.close,
                            variant: AppButtonVariant.outline,
                            isFullWidth: false,
                            onPressed: state.isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(false),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppActionButton(
                              key: const Key('my_submission_delete_button'),
                              label: l10n.classworkDeleteSubmissionAction,
                              loadingLabel:
                                  l10n.classworkDeletingSubmissionAction,
                              variant: AppButtonVariant.danger,
                              icon: AppIcons.trash,
                              isLoading: state.isSubmitting,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => _confirmDelete(context),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
