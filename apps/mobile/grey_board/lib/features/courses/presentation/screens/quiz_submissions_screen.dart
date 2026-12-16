import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_responsive_grid.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../data/datasources/course_quizzes_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../../domain/entities/quiz_submission.dart';
import '../bloc/quiz_submissions_bloc.dart';
import '../bloc/quiz_submissions_event.dart';
import '../bloc/quiz_submissions_state.dart';
import '../utils/quiz_ui_helper.dart';
import '../widgets/cheating_report_sheet.dart';
import '../widgets/classwork_skeleton.dart';
import '../widgets/components/quiz_submissions_desktop_layout.dart';
import '../widgets/components/quiz_submissions_mobile_layout.dart';
import '../widgets/components/quiz_submissions_tablet_layout.dart';
import '../widgets/quiz_submission_detail_sheet.dart';
import '../widgets/quiz_submission_list_card.dart';
import '../widgets/quiz_submissions_header.dart';

/// Full-screen Instructor Quiz Submissions Review, Written Answer Grading,
/// Overall Score Override, Publish Grades & Tier-1 Proctoring Report hub for
/// `/courses/:courseId/quizzes/:quizId/submissions`.
class QuizSubmissionsScreen extends StatefulWidget {
  final String courseId;
  final String quizId;
  final CourseDetail? initialCourse;
  final CourseQuiz? initialQuiz;
  final QuizSubmissionsBloc? bloc;
  final MediaUrlResolver mediaUrlResolver;

  const QuizSubmissionsScreen({
    super.key,
    required this.courseId,
    required this.quizId,
    this.initialCourse,
    this.initialQuiz,
    this.bloc,
    this.mediaUrlResolver = const MediaUrlResolver(),
  });

  @override
  State<QuizSubmissionsScreen> createState() => _QuizSubmissionsScreenState();
}

class _QuizSubmissionsScreenState extends State<QuizSubmissionsScreen> {
  late final QuizSubmissionsBloc _bloc;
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
      _bloc = sl<QuizSubmissionsBloc>(
        param1: QuizSubmissionsBlocParams(
          courseId: widget.courseId,
          quizId: widget.quizId,
          initialCourse: widget.initialCourse,
          initialQuiz: widget.initialQuiz,
        ),
      );
      _ownsBloc = true;
    }
    _bloc.add(const QuizSubmissionsStarted());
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
    _bloc.add(const QuizSubmissionsStarted(forceRefresh: true));
    await _bloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != QuizSubmissionsStatus.loading,
    );
  }

  Future<void> _confirmPublish(QuizSubmissionsState state) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkQuizPublishConfirmTitle,
      message: l10n.classworkPublishConfirmMessage(
        state.gradedCount,
        state.pendingCount,
      ),
      confirmLabel: l10n.classworkPublishGradesAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.publish,
    );
    if (!confirmed || !mounted) return;
    _bloc.add(const QuizGradesPublishRequested());
  }

  Widget _buildListContent(
    BuildContext context,
    QuizSubmissionsState state, {
    required int columns,
  }) {
    final l10n = context.l10n;

    if (!state.hasLoadedList &&
        (state.status == QuizSubmissionsStatus.initial ||
            state.status == QuizSubmissionsStatus.loading)) {
      return const ClassworkSkeletonList(itemCount: 4);
    }

    if (!state.hasLoadedList && state.status == QuizSubmissionsStatus.error) {
      return EmptyStateIndicator(
        icon: AppIcons.statusError,
        title: l10n.classworkSubmissionsLoadErrorTitle,
        message: QuizUiHelper.resolveError(
          state.actionErrorCode,
          state.actionError,
          l10n,
        ),
        actionText: l10n.retry,
        onAction: () =>
            _bloc.add(const QuizSubmissionsStarted(forceRefresh: true)),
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

    final showProctoring = state.quiz?.enableCheatDetection ?? false;

    Widget buildCard(QuizSubmissionListItem item) {
      return QuizSubmissionListCard(
        item: item,
        showProctoringAction: showProctoring,
        isBusy: state.busySubmissionIds.contains(item.submissionId),
        onOpenDetail: () => QuizSubmissionDetailSheet.showAndGrade(
          context,
          bloc: _bloc,
          item: item,
          mediaUrlResolver: widget.mediaUrlResolver,
        ),
        onOpenProctoring: showProctoring
            ? () => CheatingReportSheet.show(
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

    return BlocProvider<QuizSubmissionsBloc>.value(
      value: _bloc,
      child: BlocConsumer<QuizSubmissionsBloc, QuizSubmissionsState>(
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
              l10n.classworkQuizErrorInstructorOnly,
            );
            _exitToClasswork();
            return;
          }
          if (state.publishSuccess) {
            SnackBarUtils.showSuccess(
              context,
              l10n.classworkGradesPublishedToast,
            );
            _bloc.add(const QuizSubmissionsFeedbackCleared());
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            final isAlreadyPublished =
                state.actionErrorCode ==
                CourseQuizzesRemoteDataSourceImpl.alreadyPublishedErrorCode;
            if (isAlreadyPublished) {
              SnackBarUtils.showInfo(
                context,
                l10n.classworkGradesAlreadyPublishedToast,
              );
            } else {
              SnackBarUtils.showError(
                context,
                QuizUiHelper.resolveError(
                  state.actionErrorCode,
                  state.actionError,
                  l10n,
                ),
              );
            }
            _bloc.add(const QuizSubmissionsFeedbackCleared());
          }
        },
        builder: (context, state) {
          final titleText = state.quiz?.title.isNotEmpty == true
              ? state.quiz!.title
              : l10n.classworkQuizSubmissionsTitle;

          final header = QuizSubmissionsHeader(
            state: state,
            searchController: _searchController,
            onSearchChanged: (q) => _bloc.add(QuizSubmissionsSearchChanged(q)),
            onFilterChanged: (f) => _bloc.add(QuizSubmissionsFilterChanged(f)),
            onPublishPressed: () => _confirmPublish(state),
          );

          return FeatureSubScreenShell(
            enableScroll: false,
            title: titleText,
            titleIcon: AppIcons.quiz,
            body: AdaptiveLayoutManager(
              mobileLayout: (_) => QuizSubmissionsMobileLayout(
                header: header,
                content: _buildListContent(context, state, columns: 1),
                onRefresh: _onRefresh,
              ),
              tabletLayout: (_) => QuizSubmissionsTabletLayout(
                header: header,
                content: _buildListContent(context, state, columns: 2),
                onRefresh: _onRefresh,
              ),
              desktopLayout: (_) => QuizSubmissionsDesktopLayout(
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
