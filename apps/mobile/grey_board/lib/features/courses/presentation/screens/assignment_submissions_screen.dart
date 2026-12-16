import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_responsive_grid.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../data/datasources/course_assignments_remote_data_source.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/assignment_submissions_bloc.dart';
import '../bloc/assignment_submissions_event.dart';
import '../bloc/assignment_submissions_state.dart';
import '../utils/classwork_ui_helper.dart';
import '../widgets/assignment_submissions_header.dart';
import '../widgets/classwork_skeleton.dart';
import '../widgets/components/assignment_submissions_desktop_layout.dart';
import '../widgets/components/assignment_submissions_mobile_layout.dart';
import '../widgets/components/assignment_submissions_tablet_layout.dart';
import '../widgets/plagiarism_report_sheet.dart';
import '../widgets/submission_detail_sheet.dart';
import '../widgets/submission_list_card.dart';

/// Full-screen Instructor Submissions Review, Grading, Publish Grades &
/// Tier-1 Plagiarism Report hub for `/courses/:courseId/assignments/:assignmentId/submissions`.
class AssignmentSubmissionsScreen extends StatefulWidget {
  final String courseId;
  final String assignmentId;
  final CourseDetail? initialCourse;
  final CourseAssignment? initialAssignment;
  final AssignmentSubmissionsBloc? bloc;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;

  const AssignmentSubmissionsScreen({
    super.key,
    required this.courseId,
    required this.assignmentId,
    this.initialCourse,
    this.initialAssignment,
    this.bloc,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
  });

  @override
  State<AssignmentSubmissionsScreen> createState() =>
      _AssignmentSubmissionsScreenState();
}

class _AssignmentSubmissionsScreenState
    extends State<AssignmentSubmissionsScreen> {
  late final AssignmentSubmissionsBloc _bloc;
  late final bool _ownsBloc;
  final TextEditingController _searchController = TextEditingController();
  bool _exited = false;

  @override
  void initState() {
    super.initState();
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      _bloc = sl<AssignmentSubmissionsBloc>(
        param1: AssignmentSubmissionsBlocParams(
          courseId: widget.courseId,
          assignmentId: widget.assignmentId,
          initialCourse: widget.initialCourse,
          initialAssignment: widget.initialAssignment,
        ),
      );
      _ownsBloc = true;
    }
    _bloc.add(const AssignmentSubmissionsStarted());
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  void _exitToCourses() {
    if (_exited || !mounted) return;
    _exited = true;
    if (GoRouter.maybeOf(context) != null) {
      context.go(AppRouter.coursesPath);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _exitToClasswork() {
    if (_exited || !mounted) return;
    _exited = true;
    if (GoRouter.maybeOf(context) != null) {
      context.go(
        AppRouter.courseDetailLocation(
          widget.courseId,
          tab: CourseWorkspaceTab.classwork,
        ),
      );
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _onRefresh() async {
    _bloc.add(const AssignmentSubmissionsStarted(forceRefresh: true));
    await _bloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != AssignmentSubmissionsStatus.loading,
    );
  }

  Future<void> _confirmPublish(AssignmentSubmissionsState state) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkPublishConfirmTitle,
      message: l10n.classworkPublishConfirmMessage(
        state.gradedCount,
        state.pendingCount,
      ),
      confirmLabel: l10n.classworkPublishGradesAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.publish,
    );
    if (!confirmed || !mounted) return;
    _bloc.add(const AssignmentGradesPublishRequested());
  }

  Widget _buildListContent(
    BuildContext context,
    AssignmentSubmissionsState state, {
    required int columns,
  }) {
    final l10n = context.l10n;

    if (!state.hasLoadedList &&
        (state.status == AssignmentSubmissionsStatus.initial ||
            state.status == AssignmentSubmissionsStatus.loading)) {
      return const ClassworkSkeletonList(itemCount: 4);
    }

    if (!state.hasLoadedList &&
        state.status == AssignmentSubmissionsStatus.error) {
      return EmptyStateIndicator(
        icon: AppIcons.statusError,
        title: l10n.classworkSubmissionsLoadErrorTitle,
        message: ClassworkUiHelper.resolveError(
          state.actionErrorCode,
          state.actionError,
          l10n,
        ),
        actionText: l10n.retry,
        onAction: () =>
            _bloc.add(const AssignmentSubmissionsStarted(forceRefresh: true)),
      );
    }

    final filtered = state.filteredSubmissions;
    if (state.submissions.isEmpty) {
      return EmptyStateIndicator(
        icon: AppIcons.assignmentTurnedIn,
        title: l10n.classworkSubmissionsEmptyTitle,
        message: l10n.classworkSubmissionsEmptyMessage,
      );
    }

    if (filtered.isEmpty) {
      return EmptyStateIndicator(
        icon: AppIcons.search,
        title: l10n.classworkSubmissionsNoMatchesTitle,
        message: l10n.classworkSubmissionsNoMatchesMessage,
      );
    }

    Widget buildCard(AssignmentSubmissionListItem item) {
      final showPlagiarism =
          (state.assignment?.checkPlagiarism ?? false) || item.isCheated;
      return SubmissionListCard(
        item: item,
        maxPoints: state.assignment?.maxPoints,
        canGrade: state.canGrade,
        showPlagiarismAction: showPlagiarism,
        isBusy: state.busySubmissionIds.contains(item.submissionId),
        onOpenDetail: () => SubmissionDetailSheet.showAndGrade(
          context,
          bloc: _bloc,
          item: item,
          onOpenAttachmentOverride: widget.onOpenAttachmentOverride,
          onOpenMediaOverride: widget.onOpenMediaOverride,
        ),
        onOpenPlagiarism: showPlagiarism
            ? () => PlagiarismReportSheet.show(
                context,
                bloc: _bloc,
                submissionId: item.submissionId,
              )
            : null,
      );
    }

    if (columns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < filtered.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
            buildCard(filtered[i]),
          ],
        ],
      );
    }

    return AppResponsiveGridBuilder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: columns,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      itemCount: filtered.length,
      itemBuilder: (_, index) => buildCard(filtered[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider<AssignmentSubmissionsBloc>.value(
      value: _bloc,
      child:
          BlocConsumer<AssignmentSubmissionsBloc, AssignmentSubmissionsState>(
            listenWhen: (prev, curr) =>
                prev.actionTimestamp != curr.actionTimestamp ||
                prev.nonInstructorForbidden != curr.nonInstructorForbidden ||
                prev.accessRevoked != curr.accessRevoked,
            listener: (context, state) {
              if (ModalRoute.of(context)?.isCurrent != true) return;

              if (state.accessRevoked) {
                SnackBarUtils.showError(
                  context,
                  state.actionError != null && state.actionError!.isNotEmpty
                      ? state.actionError!
                      : l10n.courseAccessRevokedToast,
                );
                _exitToCourses();
                return;
              }
              if (state.nonInstructorForbidden) {
                SnackBarUtils.showError(
                  context,
                  l10n.classworkErrorInstructorOnly,
                );
                _exitToClasswork();
                return;
              }
              if (state.publishSuccess) {
                SnackBarUtils.showSuccess(
                  context,
                  l10n.classworkGradesPublishedToast,
                );
                _bloc.add(const AssignmentSubmissionsFeedbackCleared());
                return;
              }
              if (state.actionError != null && state.actionError!.isNotEmpty) {
                final isAlreadyPublished =
                    state.actionErrorCode ==
                    CourseAssignmentsRemoteDataSourceImpl
                        .alreadyPublishedErrorCode;
                if (isAlreadyPublished) {
                  SnackBarUtils.showInfo(
                    context,
                    l10n.classworkGradesAlreadyPublishedToast,
                  );
                } else {
                  SnackBarUtils.showError(
                    context,
                    ClassworkUiHelper.resolveError(
                      state.actionErrorCode,
                      state.actionError,
                      l10n,
                    ),
                  );
                }
                _bloc.add(const AssignmentSubmissionsFeedbackCleared());
              }
            },
            builder: (context, state) {
              final titleText = state.assignment?.title.isNotEmpty == true
                  ? state.assignment!.title
                  : l10n.classworkSubmissionsTitle;

              final header = AssignmentSubmissionsHeader(
                state: state,
                searchController: _searchController,
                onSearchChanged: (q) =>
                    _bloc.add(AssignmentSubmissionsSearchChanged(q)),
                onFilterChanged: (f) =>
                    _bloc.add(AssignmentSubmissionsFilterChanged(f)),
                onPublishPressed: () => _confirmPublish(state),
              );

              return FeatureSubScreenShell(
                enableScroll: false,
                title: titleText,
                titleIcon: AppIcons.assignmentTurnedIn,
                body: AdaptiveLayoutManager(
                  mobileLayout: (_) => AssignmentSubmissionsMobileLayout(
                    header: header,
                    content: _buildListContent(context, state, columns: 1),
                    onRefresh: _onRefresh,
                  ),
                  tabletLayout: (_) => AssignmentSubmissionsTabletLayout(
                    header: header,
                    content: _buildListContent(context, state, columns: 2),
                    onRefresh: _onRefresh,
                  ),
                  desktopLayout: (_) => AssignmentSubmissionsDesktopLayout(
                    header: header,
                    content: _buildListContent(context, state, columns: 3),
                    onRefresh: _onRefresh,
                  ),
                ),
              );
            },
          ),
    );
  }
}
