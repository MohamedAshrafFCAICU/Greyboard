import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/announcement_comments_cubit.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_calendar_bloc.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_offline_vault_cubit.dart';
import '../bloc/course_offline_vault_state.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_settings_cubit.dart';
import '../bloc/course_workspace_bloc.dart';
import '../bloc/course_workspace_event.dart';
import '../bloc/course_workspace_state.dart';
import '../bloc/remove_course_cubit.dart';
import '../utils/course_ui_helper.dart';
import '../utils/course_workspace_tab_router.dart';
import '../utils/workspace_scroll_coordinator.dart';
import '../utils/workspace_tab_blocs_coordinator.dart';
import '../widgets/announcement_editor_sheet.dart';
import '../widgets/attendance_check_in_sheet.dart';
import '../widgets/course_info_sheet.dart';
import '../widgets/course_offline_banner_button.dart';
import '../widgets/course_offline_vault_sheet.dart';
import '../widgets/course_settings_sheet.dart';
import '../widgets/course_workspace_skeleton.dart';
import '../widgets/create_course_sheet.dart';
import '../widgets/grade_import_sheet.dart';
import '../widgets/grades_tab_sliver.dart';
import '../widgets/material_upload_sheet.dart';
import '../widgets/quiz_editor_draft.dart';
import '../widgets/remove_course_sheet.dart';

/// Course Workspace shell for `/courses/:courseId` and `/courses/:courseId/:tab`.
class CourseWorkspaceScreen extends StatefulWidget {
  final String courseId;
  final CourseWorkspaceTab initialTab;
  final bool? isArchivedHint;
  final CourseWorkspaceBloc? bloc;
  final CourseSettingsCubit? settingsCubit;
  final RemoveCourseCubit? removeCubit;
  final CoverImagePickerCallback? pickCoverImage;
  final MediaUrlResolver? mediaUrlResolver;
  final AnnouncementsBloc? announcementsBloc;
  final AnnouncementAttachmentPickerCallback? pickAnnouncementAttachments;
  final ClassworkBloc? classworkBloc;
  final AnnouncementAttachmentPickerCallback? pickClassworkAttachments;
  final CourseQuizzesBloc? quizzesBloc;
  final QuizQuestionImagePickCallback? pickQuizQuestionImage;
  final AnnouncementCommentsCubit Function(CourseAnnouncement announcement)?
  announcementCommentsCubitBuilder;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;
  final CourseContentBloc? contentBloc;
  final ContentFilePickerCallback? pickMaterialFile;
  final CourseOfflineVaultCubit? offlineVaultCubit;
  final CoursePeopleBloc? peopleBloc;
  final CourseAttendanceBloc? attendanceBloc;
  final CourseCalendarBloc? calendarBloc;
  final CourseGradesBloc? gradesBloc;
  final CourseLiveSessionsBloc? liveSessionsBloc;
  final GradebookPickExcelCallback? pickGradebookExcelFile;
  final GradebookSaveFileCallback? saveGradebookFileOverride;
  final void Function(CourseDetail course, CourseLiveSession session)?
  onOpenLiveRoomOverride;
  final AppLifecycleNotifier? lifecycleNotifier;
  final AttendanceCameraScannerBuilder? attendanceCameraScannerBuilder;
  final String? currentUserId;
  final String? currentUserFullName;

  const CourseWorkspaceScreen({
    super.key,
    required this.courseId,
    this.initialTab = CourseWorkspaceTab.announcements,
    this.isArchivedHint,
    this.bloc,
    this.settingsCubit,
    this.removeCubit,
    this.pickCoverImage,
    this.mediaUrlResolver,
    this.announcementsBloc,
    this.pickAnnouncementAttachments,
    this.classworkBloc,
    this.pickClassworkAttachments,
    this.quizzesBloc,
    this.pickQuizQuestionImage,
    this.announcementCommentsCubitBuilder,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
    this.contentBloc,
    this.pickMaterialFile,
    this.offlineVaultCubit,
    this.peopleBloc,
    this.attendanceBloc,
    this.calendarBloc,
    this.gradesBloc,
    this.liveSessionsBloc,
    this.pickGradebookExcelFile,
    this.saveGradebookFileOverride,
    this.onOpenLiveRoomOverride,
    this.lifecycleNotifier,
    this.attendanceCameraScannerBuilder,
    this.currentUserId,
    this.currentUserFullName,
  });

  @override
  State<CourseWorkspaceScreen> createState() => _CourseWorkspaceScreenState();
}

class _CourseWorkspaceScreenState extends State<CourseWorkspaceScreen> {
  late final CourseWorkspaceBloc _bloc;
  late final bool _ownsBloc;
  late final WorkspaceTabBlocsCoordinator _coordinator;
  late final String? _currentUserId;
  late final String? _currentUserFullName;
  late final AppLifecycleNotifier? _lifecycleNotifier;
  late final MediaUrlResolver _mediaUrlResolver;
  final WorkspaceScrollCoordinator _scrollCoordinator =
      WorkspaceScrollCoordinator();
  bool _exited = false;

  @override
  void initState() {
    super.initState();
    _mediaUrlResolver =
        widget.mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());
    final session = sl.isRegistered<ISessionController>()
        ? sl<ISessionController>().current
        : null;
    _currentUserId = widget.currentUserId ?? session?.userId;
    _currentUserFullName = widget.currentUserFullName ?? session?.fullName;
    _lifecycleNotifier =
        widget.lifecycleNotifier ??
        (sl.isRegistered<AppLifecycleNotifier>()
            ? sl<AppLifecycleNotifier>()
            : null);
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      _bloc = sl<CourseWorkspaceBloc>(
        param1: CourseWorkspaceBlocParams(
          courseId: widget.courseId,
          initialTab: widget.initialTab,
          isArchivedHint: widget.isArchivedHint,
        ),
      );
      _ownsBloc = true;
    }
    _coordinator = WorkspaceTabBlocsCoordinator.resolve(
      courseId: widget.courseId,
      seededCourse: _bloc.state.course,
      announcementsBlocOverride: widget.announcementsBloc,
      classworkBlocOverride: widget.classworkBloc,
      quizzesBlocOverride: widget.quizzesBloc,
      contentBlocOverride: widget.contentBloc,
      offlineVaultCubitOverride: widget.offlineVaultCubit,
      peopleBlocOverride: widget.peopleBloc,
      attendanceBlocOverride: widget.attendanceBloc,
      calendarBlocOverride: widget.calendarBloc,
      gradesBlocOverride: widget.gradesBloc,
      liveSessionsBlocOverride: widget.liveSessionsBloc,
    );
    _bloc.add(const CourseWorkspaceLoadRequested());
    _coordinator.ensureLoadedForTab(
      _bloc.state.activeTab,
      course: _bloc.state.course,
    );
  }

  @override
  void didUpdateWidget(covariant CourseWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectTab(widget.initialTab);
    }
  }

  void _selectTab(CourseWorkspaceTab nextTab) {
    final currentTab = _bloc.state.activeTab;
    if (currentTab == nextTab) return;
    _scrollCoordinator.saveOffsetFor(currentTab);
    _bloc.add(CourseWorkspaceTabSelected(nextTab));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollCoordinator.restoreOffsetFor(nextTab);
    });
  }

  @override
  void dispose() {
    _scrollCoordinator.dispose();
    if (_ownsBloc) _bloc.close();
    _coordinator.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() => _coordinator.refreshActiveTab(
    workspaceBloc: _bloc,
    activeTab: _bloc.state.activeTab,
    course: _bloc.state.course,
  );

  void _exitWorkspace() {
    if (_exited || !mounted) return;
    _exited = true;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRouter.coursesPath);
    }
  }

  Future<void> _openSettingsSheet(CourseDetail course) async {
    final outcome = await CourseSettingsSheet.show(
      context,
      course: course,
      cubit: widget.settingsCubit,
      pickCoverImage: widget.pickCoverImage,
      mediaUrlResolver: _mediaUrlResolver,
    );
    if (!mounted || outcome == null) return;
    if (outcome.accessRevoked) {
      SnackBarUtils.showError(context, context.l10n.courseAccessRevokedToast);
      _exitWorkspace();
      return;
    }
    if (outcome.updatedCourse != null) {
      SnackBarUtils.showSuccess(context, context.l10n.courseUpdatedToast);
    }
  }

  Future<void> _confirmArchiveToggle(
    CourseDetail course, {
    required bool archive,
  }) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: archive
          ? l10n.courseArchiveConfirmTitle
          : l10n.courseUnarchiveConfirmTitle,
      message: archive
          ? l10n.courseArchiveConfirmMessage(course.courseName)
          : l10n.courseUnarchiveConfirmMessage(course.courseName),
      confirmLabel: archive
          ? l10n.courseArchiveAction
          : l10n.courseUnarchiveAction,
      cancelLabel: l10n.cancel,
      icon: archive ? AppIcons.archivedFill : AppIcons.unarchive,
    );
    if (!confirmed || !mounted) return;
    _bloc.add(CourseWorkspaceArchiveToggled(archive: archive));
  }

  Future<void> _confirmLeaveCourse(CourseDetail course) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.leaveCourseConfirmTitle,
      message: l10n.leaveCourseConfirmMessage(course.courseName),
      confirmLabel: l10n.leaveCourseAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.leaveCourse,
    );
    if (!confirmed || !mounted) return;
    _bloc.add(const CourseWorkspaceLeaveRequested());
  }

  Future<void> _openRemoveSheet(CourseDetail course) async {
    final outcome = await RemoveCourseSheet.show(
      context,
      course: course,
      cubit: widget.removeCubit,
    );
    if (!mounted || outcome == null) return;
    if (outcome.accessRevoked) {
      SnackBarUtils.showError(context, context.l10n.courseAccessRevokedToast);
      _exitWorkspace();
      return;
    }
    final result = outcome.result;
    if (result == null) return;
    if (result.courseDeleted) {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.courseDeletedSuccessToast,
      );
      _exitWorkspace();
    } else {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.courseDataClearedSuccessToast,
      );
    }
  }

  List<Widget> _buildAppBarActions(
    BuildContext context,
    CourseWorkspaceState state,
  ) => CourseWorkspaceTabRouter.buildAppBarActions(
    context,
    state: state,
    onActionSelected: (action) {
      final course = state.course;
      if (course == null) return;
      switch (action) {
        case WorkspaceHeaderAction.info:
          CourseInfoSheet.show(context, course: course);
        case WorkspaceHeaderAction.settings:
          _openSettingsSheet(course);
        case WorkspaceHeaderAction.archive:
          _confirmArchiveToggle(course, archive: true);
        case WorkspaceHeaderAction.unarchive:
          _confirmArchiveToggle(course, archive: false);
        case WorkspaceHeaderAction.leave:
          _confirmLeaveCourse(course);
        case WorkspaceHeaderAction.remove:
          _openRemoveSheet(course);
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider<CourseWorkspaceBloc>.value(
      value: _bloc,
      child: BlocConsumer<CourseWorkspaceBloc, CourseWorkspaceState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.didLeave != curr.didLeave ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.activeTab != curr.activeTab ||
            prev.course?.userRole != curr.course?.userRole ||
            prev.course?.allowWaitlist != curr.course?.allowWaitlist ||
            prev.course?.isArchived != curr.course?.isArchived,
        listener: (context, state) {
          _coordinator.syncCourseMetadata(state.course);
          _coordinator.ensureLoadedForTab(
            state.activeTab,
            course: state.course,
          );
          if (ModalRoute.of(context)?.isCurrent != true) return;

          if (state.didLeave) {
            final name = state.course?.courseName ?? l10n.courseWorkspaceTitle;
            SnackBarUtils.showSuccess(
              context,
              l10n.leftCourseSuccessToast(name),
            );
            _exitWorkspace();
            return;
          }
          if (state.accessRevoked) {
            SnackBarUtils.showError(
              context,
              state.actionError ?? l10n.courseAccessRevokedToast,
            );
            _exitWorkspace();
            return;
          }
          if (state.actionMessage == CourseWorkspaceBloc.archivedMessageKey) {
            SnackBarUtils.showSuccess(context, l10n.courseArchivedSuccessToast);
            _bloc.add(const CourseWorkspaceFeedbackCleared());
            return;
          }
          if (state.actionMessage == CourseWorkspaceBloc.unarchivedMessageKey) {
            SnackBarUtils.showSuccess(
              context,
              l10n.courseUnarchivedSuccessToast,
            );
            _bloc.add(const CourseWorkspaceFeedbackCleared());
            return;
          }
          if ((state.actionError != null && state.actionError!.isNotEmpty) ||
              (state.actionErrorCode != null &&
                  state.actionErrorCode!.isNotEmpty)) {
            SnackBarUtils.showError(
              context,
              CourseUiHelper.resolveArchiveErrorMessage(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            _bloc.add(const CourseWorkspaceFeedbackCleared());
          }
        },
        builder: (context, state) {
          final shell = FeatureSubScreenShell(
            enableScroll: false,
            title: state.course?.courseName ?? l10n.courseWorkspaceTitle,
            titleIcon: AppIcons.coursesFill,
            leadingActions: _buildAppBarActions(context, state),
            floatingActionButton:
                CourseWorkspaceTabRouter.buildFloatingActionButton(
                  state: state,
                  coordinator: _coordinator,
                  pickAnnouncementAttachments:
                      widget.pickAnnouncementAttachments,
                  pickClassworkAttachments: widget.pickClassworkAttachments,
                  pickQuizQuestionImage: widget.pickQuizQuestionImage,
                  pickMaterialFile: widget.pickMaterialFile,
                  lifecycleNotifier: _lifecycleNotifier,
                  attendanceCameraScannerBuilder:
                      widget.attendanceCameraScannerBuilder,
                  pickGradebookExcelFile: widget.pickGradebookExcelFile,
                  onAccessRevoked: () {
                    if (!mounted) return;
                    SnackBarUtils.showError(
                      context,
                      l10n.courseAccessRevokedToast,
                    );
                    _exitWorkspace();
                  },
                ),
            body: _buildBody(context, state),
          );
          final vaultCubit = _coordinator.offlineVaultCubit;
          if (vaultCubit == null) return shell;
          return BlocListener<CourseOfflineVaultCubit, CourseOfflineVaultState>(
            bloc: vaultCubit,
            listenWhen: (prev, curr) =>
                prev.feedbackTimestamp != curr.feedbackTimestamp ||
                prev.accessRevoked != curr.accessRevoked,
            listener: (context, vaultState) {
              if (ModalRoute.of(context)?.isCurrent != true) return;
              CourseOfflineVaultSheet.handleFeedback(
                context,
                vaultState,
                vaultCubit,
                onAccessRevoked: () {
                  SnackBarUtils.showError(
                    context,
                    l10n.courseAccessRevokedToast,
                  );
                  _exitWorkspace();
                },
              );
            },
            child: shell,
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, CourseWorkspaceState state) {
    final l10n = context.l10n;

    if (!state.hasCourse &&
        (state.status == CourseWorkspaceStatus.initial ||
            state.status == CourseWorkspaceStatus.loading)) {
      return const CourseWorkspaceSkeleton();
    }

    if (!state.hasCourse) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: AppLayout.subScreenBottomClearance(context),
        ),
        child: EmptyStateIndicator(
          icon: AppIcons.statusError,
          title: l10n.courseWorkspaceLoadErrorTitle,
          message: CourseUiHelper.resolveArchiveErrorMessage(
            state.actionErrorCode,
            state.actionError,
            l10n,
          ),
          actionText: l10n.retry,
          onAction: () =>
              _bloc.add(const CourseWorkspaceLoadRequested(forceRefresh: true)),
        ),
      );
    }

    final course = state.course!;
    final Widget? tabSliver = CourseWorkspaceTabRouter.buildActiveTabSliver(
      context,
      course: course,
      activeTab: state.activeTab,
      l10n: l10n,
      coordinator: _coordinator,
      currentUserId: _currentUserId,
      currentUserFullName: _currentUserFullName,
      mediaUrlResolver: _mediaUrlResolver,
      lifecycleNotifier: _lifecycleNotifier,
      pickAnnouncementAttachments: widget.pickAnnouncementAttachments,
      pickClassworkAttachments: widget.pickClassworkAttachments,
      pickQuizQuestionImage: widget.pickQuizQuestionImage,
      commentsCubitBuilder: widget.announcementCommentsCubitBuilder,
      onOpenAttachmentOverride: widget.onOpenAttachmentOverride,
      onOpenMediaOverride: widget.onOpenMediaOverride,
      pickMaterialFile: widget.pickMaterialFile,
      attendanceCameraScannerBuilder: widget.attendanceCameraScannerBuilder,
      pickGradebookExcelFile: widget.pickGradebookExcelFile,
      saveGradebookFileOverride: widget.saveGradebookFileOverride,
      onOpenLiveRoomOverride: widget.onOpenLiveRoomOverride,
      onAccessRevoked: () {
        if (!mounted) return;
        SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
        _exitWorkspace();
      },
    );
    final vaultCubit = _coordinator.offlineVaultCubit;
    final Widget? offlineAction = vaultCubit != null
        ? CourseOfflineBannerButton(
            cubit: vaultCubit,
            onPressed: () => CourseOfflineVaultSheet.show(
              context,
              course: course,
              cubit: vaultCubit,
            ),
          )
        : null;

    final isBusy = state.isLeaving || state.isArchiving;
    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: CourseWorkspaceTabRouter.buildAdaptiveLayouts(
          course: course,
          activeTab: state.activeTab,
          onTabSelected: _selectTab,
          onRefresh: _handleRefresh,
          mediaUrlResolver: _mediaUrlResolver,
          tabSliver: tabSliver,
          offlineAction: offlineAction,
          scrollCoordinator: _scrollCoordinator,
          coordinator: _coordinator,
        ),
      ),
    );
  }
}
