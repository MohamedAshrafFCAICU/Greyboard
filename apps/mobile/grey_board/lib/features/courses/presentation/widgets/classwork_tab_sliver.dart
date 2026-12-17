import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/secure_media_preview_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_sub_tab_bar.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_state.dart';
import '../utils/assignment_submissions_route_args.dart';
import '../utils/classwork_ui_helper.dart';
import '../utils/quiz_ui_helper.dart';
import 'announcement_editor_sheet.dart';
import 'assignment_card.dart';
import 'assignment_editor_sheet.dart';
import 'assignment_submit_sheet.dart';
import 'classwork_skeleton.dart';
import 'my_submission_sheet.dart';
import 'quiz_editor_draft.dart';
import 'quizzes_tab_content.dart';

/// Sliver-based Classwork tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` (Rule 15: compact `Assignments` | `Quizzes` pill toggle
/// with zero redundant `"Classwork (N)"` header).
class ClassworkTabSliver extends StatelessWidget {
  final CourseDetail course;
  final ClassworkBloc bloc;
  final CourseQuizzesBloc? quizzesBloc;
  final VoidCallback? onAccessRevoked;
  final AnnouncementAttachmentPickerCallback? pickAttachments;
  final QuizQuestionImagePickCallback? pickQuizQuestionImage;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;
  final ValueChanged<CourseAssignment>? onReviewSubmissionsOverride;
  final ValueChanged<CourseQuiz>? onReviewQuizSubmissionsOverride;

  const ClassworkTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.quizzesBloc,
    this.onAccessRevoked,
    this.pickAttachments,
    this.pickQuizQuestionImage,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
    this.onReviewSubmissionsOverride,
    this.onReviewQuizSubmissionsOverride,
  });

  Future<void> _confirmDelete(
    BuildContext context,
    CourseAssignment assignment,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkDeleteAssignmentTitle,
      message: l10n.classworkDeleteAssignmentMessage(assignment.title),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(ClassworkDeleteAssignmentRequested(assignment.id));
  }

  void _openSubmissions(BuildContext context, CourseAssignment assignment) {
    if (onReviewSubmissionsOverride != null) {
      onReviewSubmissionsOverride!(assignment);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        AppRouter.assignmentSubmissionsLocation(course.courseId, assignment.id),
        extra: AssignmentSubmissionsRouteArgs(
          course: course,
          assignment: assignment,
        ),
      );
    }
  }

  void _openAttachment(
    BuildContext context,
    CourseAssignment assignment,
    AssignmentAttachment attachment,
  ) {
    final extHint = attachment.fileExtension.isNotEmpty
        ? attachment.fileExtension
        : attachment.fileName;
    final endpointPath = ApiConstants.assignmentAttachmentDownload(
      course.courseId,
      assignment.id,
      attachment.id,
    );
    final preventRecording =
        !course.isInstructorOrCreator && course.preventRecording;
    final allowDeviceDownload =
        course.isInstructorOrCreator || course.allowDeviceDownload;
    final downloadEndpointPath = allowDeviceDownload ? endpointPath : null;

    if (MediaLimits.isAudioVideoExtension(extHint)) {
      final mediaArgs = MediaPlayerArgs(
        courseId: course.courseId,
        scope: MediaPreviewScope.classwork,
        itemId: attachment.id,
        endpointPath: endpointPath,
        downloadEndpointPath: downloadEndpointPath,
        fileName: attachment.fileName,
        fileSizeBytes: attachment.fileSize,
        isVideo: MediaLimits.isVideoExtension(extHint),
        preventRecording: preventRecording,
        allowDeviceDownload: allowDeviceDownload,
      );
      if (onOpenMediaOverride != null) {
        onOpenMediaOverride!(mediaArgs);
        return;
      }
      if (GoRouter.maybeOf(context) != null) {
        context.push(
          AppRouter.mediaPlayerLocation(course.courseId),
          extra: mediaArgs,
        );
      } else {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => MediaPlayerScreen(args: mediaArgs),
          ),
        );
      }
      return;
    }

    final args = AttachmentViewerArgs(
      courseId: course.courseId,
      attachmentId: attachment.id,
      endpointPath: endpointPath,
      downloadEndpointPath: downloadEndpointPath,
      fileName: attachment.fileName,
      fileSizeBytes: attachment.fileSize,
      preventRecording: preventRecording,
      allowDeviceDownload: allowDeviceDownload,
    );
    if (onOpenAttachmentOverride != null) {
      onOpenAttachmentOverride!(args);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        AppRouter.attachmentPreviewLocation(course.courseId),
        extra: args,
      );
    } else {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => SecureAttachmentViewerScreen(args: args),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canManage = ClassworkUiHelper.canManageAssignments(course);
    final isStudent = ClassworkUiHelper.isStudentView(course);

    return BlocConsumer<ClassworkBloc, ClassworkState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.editTriggerTimestamp != curr.editTriggerTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;

        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }

        if (state.readyToEditAssignment != null &&
            state.editTriggerTimestamp != null) {
          final toEdit = state.readyToEditAssignment!;
          bloc.add(const ClassworkEditPromptConsumed());
          AssignmentEditorSheet.showAndEdit(
            context,
            courseId: course.courseId,
            bloc: bloc,
            initialAssignment: toEdit,
            pickAttachments: pickAttachments,
          );
          return;
        }

        if (state.lastMutation == ClassworkMutationKind.deleted) {
          final toast = ClassworkUiHelper.mutationSuccessToast(
            state.lastMutation,
            l10n,
          );
          if (toast != null) {
            SnackBarUtils.showSuccess(context, toast);
          }
          bloc.add(const ClassworkFeedbackCleared());
          return;
        }

        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent) {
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
        final isQuizzesSegment =
            state.activeSegment == ClassworkSegment.quizzes;
        final hasFab = isQuizzesSegment
            ? (quizzesBloc != null && QuizUiHelper.canManageQuizzes(course))
            : canManage;
        final bottomClearance = hasFab ? 72.0 : 0.0;

        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _ClassworkSegmentSubTabs(
                  activeSegment: state.activeSegment,
                  assignmentsCount: state.hasVisibleContent
                      ? state.assignments.length
                      : null,
                  quizzesBloc: quizzesBloc,
                  onChanged: (seg) => bloc.add(ClassworkSegmentChanged(seg)),
                ),
              ),
            ),
            if (isQuizzesSegment && quizzesBloc != null)
              QuizzesTabContent(
                course: course,
                bloc: quizzesBloc!,
                bottomClearance: bottomClearance,
                onAccessRevoked: onAccessRevoked,
                pickQuestionImage: pickQuizQuestionImage,
                onReviewSubmissionsOverride: onReviewQuizSubmissionsOverride,
              )
            else if (isQuizzesSegment)
              const SliverToBoxAdapter(child: _QuizzesComingSoonCard())
            else if (!state.hasVisibleContent &&
                (state.status == ClassworkStatus.initial ||
                    state.status == ClassworkStatus.loading))
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: bottomClearance),
                  child: const ClassworkSkeletonList(itemCount: 3),
                ),
              )
            else if (!state.hasVisibleContent &&
                state.status == ClassworkStatus.error)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: bottomClearance),
                  child: EmptyStateIndicator(
                    icon: AppIcons.statusError,
                    title: l10n.classworkLoadErrorTitle,
                    message: ClassworkUiHelper.resolveError(
                      state.actionErrorCode,
                      state.actionError,
                      l10n,
                    ),
                    actionText: l10n.retry,
                    onAction: () => bloc.add(
                      const ClassworkLoadRequested(forceRefresh: true),
                    ),
                  ),
                ),
              )
            else if (state.assignments.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: bottomClearance),
                  child: EmptyStateIndicator(
                    icon: AppIcons.classwork,
                    title: l10n.classworkEmptyTitle,
                    message: canManage
                        ? l10n.classworkEmptyInstructorSubtitle
                        : l10n.classworkEmptyStudentSubtitle,
                    actionText: canManage
                        ? l10n.classworkNewAssignmentAction
                        : null,
                    onAction: canManage
                        ? () => AssignmentEditorSheet.showAndCreate(
                            context,
                            courseId: course.courseId,
                            bloc: bloc,
                            pickAttachments: pickAttachments,
                          )
                        : null,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.only(bottom: bottomClearance),
                sliver: SliverList.separated(
                  itemCount: state.assignments.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (ctx, index) {
                    final assignment = state.assignments[index];
                    final mySub =
                        state.mySubmissionsByAssignmentId[assignment.id];
                    return AssignmentCard(
                      course: course,
                      assignment: assignment,
                      mySubmission: mySub,
                      isExpanded: state.expandedIds.contains(assignment.id),
                      isLoadingDetail: state.loadingDetailIds.contains(
                        assignment.id,
                      ),
                      isLoadingSubmission: state.loadingSubmissionIds.contains(
                        assignment.id,
                      ),
                      isBusy: state.busyAssignmentIds.contains(assignment.id),
                      onToggleExpand: () => bloc.add(
                        ClassworkAssignmentExpansionToggled(
                          assignment.id,
                          isStudentView: isStudent,
                        ),
                      ),
                      onReviewSubmissions: () =>
                          _openSubmissions(ctx, assignment),
                      onEdit: () => bloc.add(
                        ClassworkPrepareEditRequested(assignment.id),
                      ),
                      onDelete: () => _confirmDelete(ctx, assignment),
                      onOpenSubmitSheet: () =>
                          AssignmentSubmitSheet.showAndSubmit(
                            ctx,
                            courseId: course.courseId,
                            assignment: assignment,
                            bloc: bloc,
                            pickAttachments: pickAttachments,
                          ),
                      onViewMySubmission: () {
                        if (mySub == null) return;
                        MySubmissionSheet.showAndView(
                          ctx,
                          course: course,
                          assignment: assignment,
                          submission: mySub,
                          bloc: bloc,
                        );
                      },
                      onOpenAttachment: (att) =>
                          _openAttachment(ctx, assignment, att),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ClassworkSegmentSubTabs extends StatelessWidget {
  final ClassworkSegment activeSegment;
  final int? assignmentsCount;
  final CourseQuizzesBloc? quizzesBloc;
  final ValueChanged<ClassworkSegment> onChanged;

  const _ClassworkSegmentSubTabs({
    required this.activeSegment,
    required this.assignmentsCount,
    required this.quizzesBloc,
    required this.onChanged,
  });

  Widget _buildBar(BuildContext context, {int? quizzesCount}) {
    final l10n = context.l10n;
    return AppSubTabBar<ClassworkSegment>(
      activeValue: activeSegment,
      onChanged: onChanged,
      items: [
        AppSubTabItem<ClassworkSegment>(
          buttonKey: const Key('classwork_segment_assignments'),
          value: ClassworkSegment.assignments,
          label: l10n.classworkAssignmentsSegment,
          icon: AppIcons.classwork,
          count: assignmentsCount,
        ),
        AppSubTabItem<ClassworkSegment>(
          buttonKey: const Key('classwork_segment_quizzes'),
          value: ClassworkSegment.quizzes,
          label: l10n.classworkQuizzesSegment,
          icon: AppIcons.quiz,
          count: quizzesCount,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final qBloc = quizzesBloc;
    if (qBloc == null) return _buildBar(context);
    return BlocBuilder<CourseQuizzesBloc, CourseQuizzesState>(
      bloc: qBloc,
      buildWhen: (prev, curr) =>
          prev.hasVisibleContent != curr.hasVisibleContent ||
          prev.quizzes.length != curr.quizzes.length,
      builder: (ctx, qState) => _buildBar(
        ctx,
        quizzesCount: qState.hasVisibleContent ? qState.quizzes.length : null,
      ),
    );
  }
}

class _QuizzesComingSoonCard extends StatelessWidget {
  const _QuizzesComingSoonCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppContentCard(
      key: const Key('classwork_quizzes_stub_card'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeaderBadge(icon: AppIcons.quiz),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.classworkQuizzesComingSoonTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            l10n.classworkQuizzesComingSoonBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
