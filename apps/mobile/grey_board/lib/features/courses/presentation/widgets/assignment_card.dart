import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../utils/classwork_ui_helper.dart';
import 'assignment_card_parts.dart';

enum _AssignmentMenuAction { viewSubmissions, edit, delete }

/// Modernized 2026 monochrome expandable assignment card with a clean 2-line
/// collapsed header, high-signal status pills, `220ms` `Curves.easeOutCubic`
/// expansion, flattened tonal attachments, and Part A2 submissions trigger.
class AssignmentCard extends StatelessWidget {
  final CourseDetail course;
  final CourseAssignment assignment;
  final StudentAssignmentSubmission? mySubmission;
  final bool isExpanded;
  final bool isLoadingDetail;
  final bool isLoadingSubmission;
  final bool isBusy;
  final VoidCallback onToggleExpand;
  final VoidCallback onReviewSubmissions;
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
    required this.onReviewSubmissions,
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
    final showMenu = course.isInstructorOrCreator;
    final isStudent = ClassworkUiHelper.isStudentView(course);
    final isPastDue = assignment.isPastDueAt(DateTime.now().toUtc());
    final hasSubmitted = mySubmission != null && mySubmission!.isSubmitted;
    final showPublished = assignment.isPublishedLocally && !isStudent;
    final showStudentGraded =
        isStudent &&
        hasSubmitted &&
        mySubmission!.isGraded &&
        mySubmission!.grade != null;

    final hasHighSignalBadges =
        isPastDue || showPublished || (isStudent && hasSubmitted);

    final dueStr = l10n.classworkDueLabel(
      ClassworkUiHelper.formatDueDateTime(assignment.dueDate, localeTag),
    );
    final metaTail = <String>[
      if (course.isInstructorOrCreator)
        l10n.classworkSubmissionsCount(assignment.submissionCount),
      if (assignment.attachmentCount > 0)
        l10n.classworkAttachmentsCount(assignment.attachmentCount),
    ];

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
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: showMenu ? 0 : AppSpacing.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      assignment.title,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      l10n.classworkPointsBadge(
                                        ClassworkUiHelper.formatNumericValue(
                                          assignment.maxPoints,
                                        ),
                                      ),
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text.rich(
                                TextSpan(
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: dueStr,
                                      style: isPastDue
                                          ? TextStyle(
                                              color: theme.colorScheme.error,
                                              fontWeight: FontWeight.w600,
                                            )
                                          : null,
                                    ),
                                    if (metaTail.isNotEmpty)
                                      TextSpan(
                                        text: ' · ${metaTail.join(' · ')}',
                                      ),
                                  ],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (hasHighSignalBadges) ...[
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
                                    if (showPublished)
                                      AppStatusBadge(
                                        key: Key(
                                          'assignment_published_${assignment.id}',
                                        ),
                                        label: l10n.classworkPublishedBadge,
                                        icon: AppIcons.checkmarkCircle,
                                        variant: AppStatusBadgeVariant.success,
                                      ),
                                    if (isStudent && hasSubmitted)
                                      AppStatusBadge(
                                        label: showStudentGraded
                                            ? l10n.classworkPublishedGrade(
                                                ClassworkUiHelper.formatNumericValue(
                                                  mySubmission!.grade!,
                                                ),
                                                ClassworkUiHelper.formatNumericValue(
                                                  assignment.maxPoints,
                                                ),
                                              )
                                            : (mySubmission!.isLate
                                                  ? l10n.classworkLateBadge
                                                  : l10n.classworkSubmittedBadge),
                                        icon: showStudentGraded
                                            ? AppIcons.grades
                                            : AppIcons.checkmarkCircle,
                                        variant: showStudentGraded
                                            ? AppStatusBadgeVariant.info
                                            : (mySubmission!.isLate
                                                  ? AppStatusBadgeVariant
                                                        .warning
                                                  : AppStatusBadgeVariant
                                                        .success),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (showMenu)
                        AppPopupMenu<_AssignmentMenuAction>(
                          key: Key('assignment_menu_${assignment.id}'),
                          tooltip: l10n.classworkEditAssignmentTitle,
                          showTriggerBackground: false,
                          items: [
                            AppPopupMenuItem<_AssignmentMenuAction>(
                              itemKey: Key(
                                'assignment_view_submissions_${assignment.id}',
                              ),
                              value: _AssignmentMenuAction.viewSubmissions,
                              label: l10n.classworkViewSubmissionsMenuAction,
                              icon: AppIcons.assignmentTurnedIn,
                            ),
                            if (canManage) ...[
                              AppPopupMenuItem<_AssignmentMenuAction>(
                                itemKey: Key(
                                  'assignment_edit_${assignment.id}',
                                ),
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
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case _AssignmentMenuAction.viewSubmissions:
                                onReviewSubmissions();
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
                                  AssignmentExpandedPolicyLine(
                                    assignment: assignment,
                                  ),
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
                                  if (course.isInstructorOrCreator) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    AppActionButton(
                                      key: Key(
                                        'classwork_review_submissions_${assignment.id}',
                                      ),
                                      label: l10n
                                          .classworkReviewSubmissionsAction(
                                            assignment.submissionCount,
                                          ),
                                      icon: AppIcons.assignmentTurnedIn,
                                      variant: AppButtonVariant.outline,
                                      onPressed: onReviewSubmissions,
                                    ),
                                  ],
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
