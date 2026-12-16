import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../utils/classwork_ui_helper.dart';
import 'assignment_card_parts.dart';

enum _AssignmentMenuAction { edit, delete }

/// Expandable monochrome assignment card with smooth 220ms `AnimatedSize`,
/// lazy detail/attachment preview, instructor management menu, and student
/// submission status/actions.
class AssignmentCard extends StatelessWidget {
  final CourseDetail course;
  final CourseAssignment assignment;
  final StudentAssignmentSubmission? mySubmission;
  final bool isExpanded;
  final bool isLoadingDetail;
  final bool isLoadingSubmission;
  final bool isBusy;
  final VoidCallback onToggleExpand;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onOpenSubmitSheet;
  final VoidCallback onViewMySubmission;
  final ValueChanged<AssignmentAttachment> onOpenAttachment;

  const AssignmentCard({
    super.key,
    required this.course,
    required this.assignment,
    required this.mySubmission,
    required this.isExpanded,
    required this.isLoadingDetail,
    required this.isLoadingSubmission,
    required this.isBusy,
    required this.onToggleExpand,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenSubmitSheet,
    required this.onViewMySubmission,
    required this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final canManage = ClassworkUiHelper.canManageAssignments(course);
    final isStudent = ClassworkUiHelper.isStudentView(course);
    final isPastDue = assignment.isPastDueAt(DateTime.now().toUtc());
    final hasSubmitted = mySubmission != null && mySubmission!.isSubmitted;

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('assignment_card_${assignment.id}'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                key: Key('assignment_header_${assignment.id}'),
                onTap: onToggleExpand,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: AnimatedRotation(
                          turns: isExpanded ? (isRtl ? -0.25 : 0.25) : 0.0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            AppIcons.chevronForward,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              assignment.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      AppIcons.clock,
                                      size: 14,
                                      color: isPastDue
                                          ? theme.colorScheme.error
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      l10n.classworkDueLabel(
                                        ClassworkUiHelper.formatDueDateTime(
                                          assignment.dueDate,
                                          localeTag,
                                        ),
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isPastDue
                                                ? theme.colorScheme.error
                                                : theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                                AppStatusBadge(
                                  label: l10n.classworkPointsBadge(
                                    ClassworkUiHelper.formatNumericValue(
                                      assignment.maxPoints,
                                    ),
                                  ),
                                  icon: AppIcons.grades,
                                  variant: AppStatusBadgeVariant.neutral,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs + 2),
                            Wrap(
                              spacing: AppSpacing.xs + 2,
                              runSpacing: AppSpacing.xs,
                              children: [
                                if (isPastDue)
                                  AppStatusBadge(
                                    label: l10n.classworkPastDueBadge,
                                    variant: AppStatusBadgeVariant.danger,
                                  ),
                                if (assignment.allowLateSubmission)
                                  AppStatusBadge(
                                    label: l10n.classworkLateAllowedBadge,
                                    variant: AppStatusBadgeVariant.warning,
                                  ),
                                if (assignment.checkPlagiarism)
                                  AppStatusBadge(
                                    label: l10n.classworkPlagiarismBadge,
                                    icon: AppIcons.plagiarism,
                                    variant: AppStatusBadgeVariant.info,
                                  ),
                                if (course.isInstructorOrCreator)
                                  AppStatusBadge(
                                    label: l10n.classworkSubmissionsCount(
                                      assignment.submissionCount,
                                    ),
                                    icon: AppIcons.students,
                                    variant: AppStatusBadgeVariant.neutral,
                                  ),
                                if (isStudent && hasSubmitted)
                                  AppStatusBadge(
                                    label: l10n.classworkSubmittedBadge,
                                    icon: AppIcons.checkmarkCircle,
                                    variant: AppStatusBadgeVariant.success,
                                  ),
                                if (assignment.attachmentCount > 0)
                                  AppStatusBadge(
                                    label: l10n.classworkAttachmentsCount(
                                      assignment.attachmentCount,
                                    ),
                                    icon: AppIcons.attachment,
                                    variant: AppStatusBadgeVariant.neutral,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (canManage)
                        AppPopupMenu<_AssignmentMenuAction>(
                          key: Key('assignment_menu_${assignment.id}'),
                          tooltip: l10n.classworkEditAssignmentTitle,
                          showTriggerBackground: false,
                          items: [
                            AppPopupMenuItem<_AssignmentMenuAction>(
                              itemKey: Key('assignment_edit_${assignment.id}'),
                              value: _AssignmentMenuAction.edit,
                              label: l10n.classworkEditAssignmentTitle,
                              icon: AppIcons.edit,
                            ),
                            AppPopupMenuItem<_AssignmentMenuAction>(
                              itemKey: Key(
                                'assignment_delete_${assignment.id}',
                              ),
                              value: _AssignmentMenuAction.delete,
                              label: l10n.delete,
                              icon: AppIcons.trash,
                              isDestructive: true,
                            ),
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case _AssignmentMenuAction.edit:
                                onEdit();
                              case _AssignmentMenuAction.delete:
                                onDelete();
                            }
                          },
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
                  child: isExpanded
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (assignment.instructions != null &&
                                      assignment.instructions!
                                          .trim()
                                          .isNotEmpty)
                                    Text(
                                      assignment.instructions!.trim(),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(height: 1.45),
                                    ),
                                  AssignmentAttachmentsSection(
                                    assignment: assignment,
                                    isLoadingDetail: isLoadingDetail,
                                    onOpenAttachment: onOpenAttachment,
                                  ),
                                  if (isStudent)
                                    AssignmentStudentSubmissionStrip(
                                      course: course,
                                      assignment: assignment,
                                      submission: mySubmission,
                                      isLoadingSubmission: isLoadingSubmission,
                                      onSubmit: onOpenSubmitSheet,
                                      onViewMySubmission: onViewMySubmission,
                                    ),
                                ],
                              ),
                            ),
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
