import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_event.dart';
import '../bloc/course_quizzes_state.dart';
import '../utils/quiz_submissions_route_args.dart';
import '../utils/quiz_take_route_args.dart';
import '../utils/quiz_ui_helper.dart';
import 'classwork_skeleton.dart';
import 'quiz_answer_review_sheet.dart';
import 'quiz_card.dart';
import 'quiz_editor_draft.dart';
import 'quiz_editor_sheet.dart';

/// Sliver content for the Quizzes segment inside [ClassworkTabSliver].
class QuizzesTabContent extends StatelessWidget {
  final CourseDetail course;
  final CourseQuizzesBloc bloc;
  final double bottomClearance;
  final VoidCallback? onAccessRevoked;
  final QuizQuestionImagePickCallback? pickQuestionImage;
  final ValueChanged<CourseQuiz>? onReviewSubmissionsOverride;

  const QuizzesTabContent({
    super.key,
    required this.course,
    required this.bloc,
    required this.bottomClearance,
    this.onAccessRevoked,
    this.pickQuestionImage,
    this.onReviewSubmissionsOverride,
  });

  Future<void> _confirmDelete(BuildContext context, CourseQuiz quiz) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkDeleteQuizTitle,
      message: l10n.classworkDeleteQuizMessage(quiz.title),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CourseQuizDeleteRequested(quiz.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canManage = QuizUiHelper.canManageQuizzes(course);

    return BlocConsumer<CourseQuizzesBloc, CourseQuizzesState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.editTriggerTimestamp != curr.editTriggerTimestamp ||
          prev.reviewTriggerTimestamp != curr.reviewTriggerTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;

        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }

        if (state.readyToEditQuiz != null &&
            state.editTriggerTimestamp != null) {
          final toEdit = state.readyToEditQuiz!;
          bloc.add(const CourseQuizEditPromptConsumed());
          QuizEditorSheet.showAndEdit(
            context,
            courseId: course.courseId,
            bloc: bloc,
            initialQuiz: toEdit,
            pickQuestionImage: pickQuestionImage,
          );
          return;
        }

        if (state.reviewQuizDetail != null &&
            state.reviewTriggerTimestamp != null) {
          final toReview = state.reviewQuizDetail!;
          bloc.add(const CourseQuizReviewConsumed());
          QuizAnswerReviewSheet.show(context, quiz: toReview);
          return;
        }

        if (state.answersNotEnabledNotice) {
          SnackBarUtils.showInfo(context, l10n.classworkQuizAnswersNotEnabled);
          bloc.add(const CourseQuizzesFeedbackCleared());
          return;
        }

        if (state.lastMutation == CourseQuizMutationKind.deleted) {
          final toast = QuizUiHelper.mutationSuccessToast(
            state.lastMutation,
            l10n,
          );
          if (toast != null) {
            SnackBarUtils.showSuccess(context, toast);
          }
          bloc.add(const CourseQuizzesFeedbackCleared());
          return;
        }

        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent) {
          SnackBarUtils.showError(
            context,
            QuizUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            ),
          );
          bloc.add(const CourseQuizzesFeedbackCleared());
        }
      },
      builder: (context, state) {
        if (!state.hasVisibleContent &&
            (state.status == CourseQuizzesStatus.initial ||
                state.status == CourseQuizzesStatus.loading)) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: const ClassworkSkeletonList(itemCount: 3),
            ),
          );
        }

        if (!state.hasVisibleContent &&
            state.status == CourseQuizzesStatus.error) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.statusError,
                title: l10n.classworkQuizzesLoadErrorTitle,
                message: QuizUiHelper.resolveError(
                  state.actionErrorCode,
                  state.actionError,
                  l10n,
                ),
                actionText: l10n.retry,
                onAction: () => bloc.add(
                  const CourseQuizzesLoadRequested(forceRefresh: true),
                ),
              ),
            ),
          );
        }

        if (state.quizzes.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.quiz,
                title: l10n.classworkQuizzesEmptyTitle,
                message: canManage
                    ? l10n.classworkQuizzesEmptyInstructorSubtitle
                    : l10n.classworkQuizzesEmptyStudentSubtitle,
                actionText: canManage ? l10n.classworkNewQuizAction : null,
                onAction: canManage
                    ? () => QuizEditorSheet.showAndCreate(
                        context,
                        courseId: course.courseId,
                        bloc: bloc,
                        pickQuestionImage: pickQuestionImage,
                      )
                    : null,
              ),
            ),
          );
        }

        return SliverPadding(
          padding: EdgeInsets.only(bottom: bottomClearance),
          sliver: SliverList.separated(
            itemCount: state.quizzes.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (ctx, index) {
              final quiz = state.quizzes[index];
              return QuizCard(
                course: course,
                quiz: quiz,
                isExpanded: state.expandedIds.contains(quiz.id),
                isBusy: state.busyQuizIds.contains(quiz.id),
                onToggleExpand: () =>
                    bloc.add(CourseQuizExpansionToggled(quiz.id)),
                onEdit: () => bloc.add(CourseQuizPrepareEditRequested(quiz.id)),
                onDelete: () => _confirmDelete(ctx, quiz),
                onStartQuiz: () => ctx.push(
                  AppRouter.quizTakeLocation(course.courseId, quiz.id),
                  extra: QuizTakeRouteArgs(course: course, quiz: quiz),
                ),
                onViewAnswers: () =>
                    bloc.add(CourseQuizReviewRequested(quiz.id)),
                onReviewSubmissions: course.isInstructorOrCreator
                    ? () {
                        if (onReviewSubmissionsOverride != null) {
                          onReviewSubmissionsOverride!(quiz);
                          return;
                        }
                        if (GoRouter.maybeOf(ctx) != null) {
                          ctx.push(
                            AppRouter.quizSubmissionsLocation(
                              course.courseId,
                              quiz.id,
                            ),
                            extra: QuizSubmissionsRouteArgs(
                              course: course,
                              quiz: quiz,
                            ),
                          );
                        }
                      }
                    : null,
              );
            },
          ),
        );
      },
    );
  }
}
