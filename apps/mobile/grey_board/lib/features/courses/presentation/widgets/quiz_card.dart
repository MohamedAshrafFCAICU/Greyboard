import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';
import 'quiz_card_parts.dart';

enum _QuizMenuAction { viewSubmissions, edit, delete }

/// Modernized 2026 monochrome expandable quiz card matching [AssignmentCard]
/// with a clean 2-line header, middot metadata, high-signal status pills,
/// `220ms` `Curves.easeOutCubic` expansion, and optional Part B2/B3 seams.
class QuizCard extends StatelessWidget {
  final CourseDetail course;
  final CourseQuiz quiz;
  final bool isExpanded;
  final bool isBusy;
  final VoidCallback onToggleExpand;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStartQuiz;
  final VoidCallback? onViewAnswers;
  final VoidCallback? onReviewSubmissions;

  const QuizCard({
    super.key,
    required this.course,
    required this.quiz,
    required this.isExpanded,
    required this.isBusy,
    required this.onToggleExpand,
    required this.onEdit,
    required this.onDelete,
    this.onStartQuiz,
    this.onViewAnswers,
    this.onReviewSubmissions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final canManage = QuizUiHelper.canManageQuizzes(course);
    final showMenu =
        course.isInstructorOrCreator &&
        (onReviewSubmissions != null || canManage);
    final isStudent = QuizUiHelper.isStudentView(course);
    final displayStatus = quiz.effectiveDisplayStatusAt(DateTime.now().toUtc());
    final showPublished = quiz.isPublished && !isStudent;

    final metaParts = <String>[
      '\u2066${QuizUiHelper.formatStartDateTime(quiz.startDateTime, localeTag)}\u2069',
      l10n.classworkQuizDurationMinutes(quiz.durationMinutes),
      l10n.classworkQuizQuestionsCount(quiz.numberOfQuestions),
    ];

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('quiz_card_${quiz.id}'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                key: Key('quiz_header_${quiz.id}'),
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
                                      quiz.title,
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
                                        QuizUiHelper.formatNumericValue(
                                          quiz.totalPoints,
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
                              Text(
                                metaParts.join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs + 2),
                              Wrap(
                                spacing: AppSpacing.xs + 2,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  _buildStatusBadge(displayStatus, context),
                                  if (showPublished)
                                    AppStatusBadge(
                                      key: Key('quiz_published_${quiz.id}'),
                                      label: l10n.classworkPublishedBadge,
                                      icon: AppIcons.checkmarkCircle,
                                      variant: AppStatusBadgeVariant.success,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (showMenu)
                        AppPopupMenu<_QuizMenuAction>(
                          key: Key('quiz_menu_${quiz.id}'),
                          tooltip: l10n.classworkViewSubmissionsMenuAction,
                          showTriggerBackground: false,
                          items: [
                            if (onReviewSubmissions != null)
                              AppPopupMenuItem<_QuizMenuAction>(
                                itemKey: Key(
                                  'quiz_menu_submissions_${quiz.id}',
                                ),
                                value: _QuizMenuAction.viewSubmissions,
                                label: l10n.classworkViewSubmissionsMenuAction,
                                icon: AppIcons.assignmentTurnedIn,
                              ),
                            if (canManage) ...[
                              AppPopupMenuItem<_QuizMenuAction>(
                                itemKey: Key('quiz_menu_edit_${quiz.id}'),
                                value: _QuizMenuAction.edit,
                                label: l10n.classworkEditQuizTitle,
                                icon: AppIcons.edit,
                              ),
                              AppPopupMenuItem<_QuizMenuAction>(
                                itemKey: Key('quiz_menu_delete_${quiz.id}'),
                                value: _QuizMenuAction.delete,
                                label: l10n.delete,
                                icon: AppIcons.trash,
                                isDestructive: true,
                              ),
                            ],
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case _QuizMenuAction.viewSubmissions:
                                onReviewSubmissions?.call();
                              case _QuizMenuAction.edit:
                                onEdit();
                              case _QuizMenuAction.delete:
                                onDelete();
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: isExpanded
                      ? _QuizExpandedBody(
                          course: course,
                          quiz: quiz,
                          isStudent: isStudent,
                          canManage: canManage,
                          onStartQuiz: onStartQuiz,
                          onViewAnswers: onViewAnswers,
                          onReviewSubmissions: onReviewSubmissions,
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

  Widget _buildStatusBadge(
    QuizDisplayStatus displayStatus,
    BuildContext context,
  ) {
    final l10n = context.l10n;
    return switch (displayStatus) {
      QuizDisplayStatus.completed => AppStatusBadge(
        label: l10n.classworkQuizStatusCompleted,
        icon: AppIcons.checkmarkCircle,
        variant: AppStatusBadgeVariant.success,
      ),
      QuizDisplayStatus.active => AppStatusBadge(
        label: l10n.classworkQuizStatusActive,
        icon: AppIcons.play,
        variant: AppStatusBadgeVariant.info,
      ),
      QuizDisplayStatus.upcoming => AppStatusBadge(
        label: l10n.classworkQuizStatusUpcoming,
        icon: AppIcons.clock,
        variant: AppStatusBadgeVariant.neutral,
      ),
      QuizDisplayStatus.ended => AppStatusBadge(
        label: l10n.classworkQuizStatusEnded,
        variant: AppStatusBadgeVariant.neutral,
      ),
    };
  }
}

class _QuizExpandedBody extends StatelessWidget {
  final CourseDetail course;
  final CourseQuiz quiz;
  final bool isStudent;
  final bool canManage;
  final VoidCallback? onStartQuiz;
  final VoidCallback? onViewAnswers;
  final VoidCallback? onReviewSubmissions;

  const _QuizExpandedBody({
    required this.course,
    required this.quiz,
    required this.isStudent,
    required this.canManage,
    this.onStartQuiz,
    this.onViewAnswers,
    this.onReviewSubmissions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final nowUtc = DateTime.now().toUtc();
    final hasDescription =
        quiz.description != null && quiz.description!.trim().isNotEmpty;
    final displayStatus = quiz.effectiveDisplayStatusAt(nowUtc);
    final canStart =
        isStudent &&
        !course.isArchived &&
        displayStatus == QuizDisplayStatus.active &&
        !quiz.isSubmittedByStudent &&
        onStartQuiz != null;
    final canViewAnswers =
        isStudent && quiz.isEndedPastGraceAt(nowUtc) && onViewAnswers != null;
    final canReviewSubs = !isStudent && onReviewSubmissions != null;
    final hasAction = canStart || canViewAnswers || canReviewSubs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              QuizExpandedPolicyLine(quiz: quiz),
              if (hasDescription) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  quiz.description!.trim(),
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
              if (hasAction) ...[
                const SizedBox(height: AppSpacing.md),
                if (canStart)
                  AppActionButton(
                    key: Key('quiz_start_${quiz.id}'),
                    label: l10n.classworkQuizStartAction,
                    icon: AppIcons.play,
                    onPressed: onStartQuiz,
                  )
                else if (canViewAnswers)
                  AppActionButton(
                    key: Key('quiz_view_answers_${quiz.id}'),
                    label: l10n.classworkQuizViewAnswersAction,
                    variant: AppButtonVariant.outline,
                    icon: AppIcons.preview,
                    onPressed: onViewAnswers,
                  )
                else if (canReviewSubs)
                  AppActionButton(
                    key: Key('quiz_review_submissions_${quiz.id}'),
                    label: l10n.classworkViewSubmissionsMenuAction,
                    variant: AppButtonVariant.outline,
                    icon: AppIcons.assignmentTurnedIn,
                    onPressed: onReviewSubmissions,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
