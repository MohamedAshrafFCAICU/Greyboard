import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/announcement_comments_cubit.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/announcements_event.dart';
import '../bloc/announcements_state.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../bloc/course_offline_vault_cubit.dart';
import '../bloc/course_offline_vault_state.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_people_event.dart';
import '../bloc/course_people_state.dart';
import '../bloc/course_settings_cubit.dart';
import '../bloc/course_workspace_bloc.dart';
import '../bloc/course_workspace_event.dart';
import '../bloc/course_workspace_state.dart';
import '../bloc/remove_course_cubit.dart';
import '../utils/announcement_ui_helper.dart';
import '../utils/attendance_ui_helper.dart';
import '../utils/content_ui_helper.dart';
import '../utils/workspace_scroll_coordinator.dart';
import '../widgets/announcement_editor_sheet.dart';
import '../widgets/announcements_tab_sliver.dart';
import '../widgets/attendance_check_in_sheet.dart';
import '../widgets/attendance_generate_qr_sheet.dart';
import '../widgets/attendance_tab_sliver.dart';
import '../widgets/components/course_workspace_desktop_layout.dart';
import '../widgets/components/course_workspace_mobile_layout.dart';
import '../widgets/components/course_workspace_tablet_layout.dart';
import '../widgets/content_fab_menu.dart';
import '../widgets/content_tab_sliver.dart';
import '../widgets/course_info_sheet.dart';
import '../widgets/course_offline_banner_button.dart';
import '../widgets/course_offline_vault_sheet.dart';
import '../widgets/course_settings_sheet.dart';
import '../widgets/course_workspace_skeleton.dart';
import '../widgets/course_workspace_tab_counts_builder.dart';
import '../widgets/create_course_sheet.dart';
import '../widgets/material_upload_sheet.dart';
import '../widgets/people_tab_sliver.dart';
import '../widgets/remove_course_sheet.dart';

enum _WorkspaceAction { info, settings, leave, remove }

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
  final AnnouncementCommentsCubit Function(CourseAnnouncement announcement)?
  announcementCommentsCubitBuilder;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;
  final CourseContentBloc? contentBloc;
  final ContentFilePickerCallback? pickMaterialFile;
  final CourseOfflineVaultCubit? offlineVaultCubit;
  final CoursePeopleBloc? peopleBloc;
  final CourseAttendanceBloc? attendanceBloc;
  final AppLifecycleNotifier? lifecycleNotifier;
  final AttendanceCameraScannerBuilder? attendanceCameraScannerBuilder;
  final String? currentUserId;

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
    this.announcementCommentsCubitBuilder,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
    this.contentBloc,
    this.pickMaterialFile,
    this.offlineVaultCubit,
    this.peopleBloc,
    this.attendanceBloc,
    this.lifecycleNotifier,
    this.attendanceCameraScannerBuilder,
    this.currentUserId,
  });

  @override
  State<CourseWorkspaceScreen> createState() => _CourseWorkspaceScreenState();
}

class _CourseWorkspaceScreenState extends State<CourseWorkspaceScreen> {
  late final CourseWorkspaceBloc _bloc;
  late final bool _ownsBloc;
  late final AnnouncementsBloc? _announcementsBloc;
  late final bool _ownsAnnouncementsBloc;
  late final CourseContentBloc? _contentBloc;
  late final bool _ownsContentBloc;
  late final CourseOfflineVaultCubit? _offlineVaultCubit;
  late final bool _ownsOfflineVaultCubit;
  late final CoursePeopleBloc? _peopleBloc;
  late final bool _ownsPeopleBloc;
  late final CourseAttendanceBloc? _attendanceBloc;
  late final bool _ownsAttendanceBloc;
  late final String? _currentUserId;
  late final AppLifecycleNotifier? _lifecycleNotifier;
  late final MediaUrlResolver _mediaUrlResolver;
  final WorkspaceScrollCoordinator _scrollCoordinator =
      WorkspaceScrollCoordinator();
  bool _exited = false;
  bool _didTriggerPeopleLoad = false;
  bool _didTriggerAttendanceLoad = false;

  @override
  void initState() {
    super.initState();
    _mediaUrlResolver =
        widget.mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());
    _currentUserId =
        widget.currentUserId ??
        (sl.isRegistered<ISessionController>()
            ? sl<ISessionController>().current.userId
            : null);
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
    if (widget.announcementsBloc != null) {
      _announcementsBloc = widget.announcementsBloc!;
      _ownsAnnouncementsBloc = false;
    } else if (sl.isRegistered<AnnouncementsBloc>()) {
      _announcementsBloc = sl<AnnouncementsBloc>(
        param1: AnnouncementsBlocParams(courseId: widget.courseId),
      );
      _ownsAnnouncementsBloc = true;
    } else {
      _announcementsBloc = null;
      _ownsAnnouncementsBloc = false;
    }
    if (widget.contentBloc != null) {
      _contentBloc = widget.contentBloc!;
      _ownsContentBloc = false;
    } else if (sl.isRegistered<CourseContentBloc>()) {
      _contentBloc = sl<CourseContentBloc>(
        param1: CourseContentBlocParams(courseId: widget.courseId),
      );
      _ownsContentBloc = true;
    } else {
      _contentBloc = null;
      _ownsContentBloc = false;
    }
    if (widget.offlineVaultCubit != null) {
      _offlineVaultCubit = widget.offlineVaultCubit!;
      _ownsOfflineVaultCubit = false;
    } else if (sl.isRegistered<CourseOfflineVaultCubit>()) {
      _offlineVaultCubit = sl<CourseOfflineVaultCubit>(
        param1: CourseOfflineVaultCubitParams(courseId: widget.courseId),
      );
      _ownsOfflineVaultCubit = true;
    } else {
      _offlineVaultCubit = null;
      _ownsOfflineVaultCubit = false;
    }
    if (widget.peopleBloc != null) {
      _peopleBloc = widget.peopleBloc!;
      _ownsPeopleBloc = false;
    } else if (sl.isRegistered<CoursePeopleBloc>()) {
      _peopleBloc = sl<CoursePeopleBloc>(
        param1: CoursePeopleBlocParams(courseId: widget.courseId),
      );
      _ownsPeopleBloc = true;
    } else {
      _peopleBloc = null;
      _ownsPeopleBloc = false;
    }
    if (widget.attendanceBloc != null) {
      _attendanceBloc = widget.attendanceBloc!;
      _ownsAttendanceBloc = false;
    } else if (sl.isRegistered<CourseAttendanceBloc>()) {
      final seededCourse = _bloc.state.course;
      _attendanceBloc = sl<CourseAttendanceBloc>(
        param1: CourseAttendanceBlocParams(
          courseId: widget.courseId,
          isStudentView: seededCourse != null
              ? AttendanceUiHelper.isStudentView(seededCourse)
              : null,
        ),
      );
      _ownsAttendanceBloc = true;
    } else {
      _attendanceBloc = null;
      _ownsAttendanceBloc = false;
    }
    _bloc.add(const CourseWorkspaceLoadRequested());
    if (_bloc.state.activeTab == CourseWorkspaceTab.announcements) {
      _announcementsBloc?.add(const AnnouncementsLoadRequested());
    } else if (_bloc.state.activeTab == CourseWorkspaceTab.content) {
      _contentBloc?.add(const CourseContentLoadRequested());
    } else if (_bloc.state.activeTab == CourseWorkspaceTab.people) {
      _didTriggerPeopleLoad = true;
      _peopleBloc?.add(
        CoursePeopleLoadRequested(
          allowWaitlist: _bloc.state.course?.allowWaitlist ?? false,
        ),
      );
    } else if (_bloc.state.activeTab == CourseWorkspaceTab.attendance &&
        _bloc.state.course != null) {
      _didTriggerAttendanceLoad = true;
      _attendanceBloc?.add(
        CourseAttendanceLoadRequested(
          isStudentView: AttendanceUiHelper.isStudentView(_bloc.state.course!),
        ),
      );
    }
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
    if (_ownsBloc) {
      _bloc.close();
    }
    if (_ownsAnnouncementsBloc) {
      _announcementsBloc?.close();
    }
    if (_ownsContentBloc) {
      _contentBloc?.close();
    }
    if (_ownsOfflineVaultCubit) {
      _offlineVaultCubit?.close();
    }
    if (_ownsPeopleBloc) {
      _peopleBloc?.close();
    }
    if (_ownsAttendanceBloc) {
      _attendanceBloc?.close();
    }
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    final announcementsBloc = _announcementsBloc;
    final contentBloc = _contentBloc;
    final peopleBloc = _peopleBloc;
    final attendanceBloc = _attendanceBloc;
    final refreshAnnouncements =
        announcementsBloc != null &&
        _bloc.state.activeTab == CourseWorkspaceTab.announcements;
    final refreshContent =
        contentBloc != null &&
        _bloc.state.activeTab == CourseWorkspaceTab.content;
    final refreshPeople =
        peopleBloc != null &&
        _bloc.state.activeTab == CourseWorkspaceTab.people;
    final refreshAttendance =
        attendanceBloc != null &&
        _bloc.state.activeTab == CourseWorkspaceTab.attendance &&
        _bloc.state.course != null;

    _bloc.add(const CourseWorkspaceLoadRequested(forceRefresh: true));
    if (refreshAnnouncements) {
      announcementsBloc.add(
        const AnnouncementsLoadRequested(forceRefresh: true),
      );
    }
    if (refreshContent) {
      contentBloc.add(const CourseContentLoadRequested(forceRefresh: true));
    }
    if (refreshPeople) {
      peopleBloc.add(
        CoursePeopleLoadRequested(
          allowWaitlist: _bloc.state.course?.allowWaitlist ?? false,
          forceRefresh: true,
        ),
      );
    }
    if (refreshAttendance) {
      attendanceBloc.add(
        CourseAttendanceLoadRequested(
          isStudentView: AttendanceUiHelper.isStudentView(_bloc.state.course!),
          forceRefresh: true,
        ),
      );
    }

    await Future.wait([
      _bloc.stream.firstWhere(
        (s) => !s.isRefreshing && s.status != CourseWorkspaceStatus.loading,
      ),
      if (refreshAnnouncements)
        announcementsBloc.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != AnnouncementsStatus.loading,
        ),
      if (refreshContent)
        contentBloc.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseContentStatus.loading,
        ),
      if (refreshPeople)
        peopleBloc.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CoursePeopleStatus.loading,
        ),
      if (refreshAttendance)
        attendanceBloc.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseAttendanceStatus.loading,
        ),
    ]);
  }

  void _exitWorkspace() {
    if (_exited || !mounted) return;
    _exited = true;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRouter.coursesPath);
    }
  }

  Future<void> _openInfoSheet(CourseDetail course) async {
    await CourseInfoSheet.show(context, course: course);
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
  ) {
    final course = state.course;
    if (course == null) return const [];
    final l10n = context.l10n;

    final menuItems = <AppPopupMenuItem<_WorkspaceAction>>[
      AppPopupMenuItem<_WorkspaceAction>(
        itemKey: const Key('workspace_menu_info'),
        value: _WorkspaceAction.info,
        label: l10n.courseInfoAction,
        icon: AppIcons.statusInfo,
      ),
      if (course.isCreator && !course.isArchived)
        AppPopupMenuItem<_WorkspaceAction>(
          itemKey: const Key('workspace_menu_settings'),
          value: _WorkspaceAction.settings,
          label: l10n.courseSettingsAction,
          icon: AppIcons.settingsFill,
        ),
      if (course.isCreator)
        AppPopupMenuItem<_WorkspaceAction>(
          itemKey: const Key('workspace_menu_remove'),
          value: _WorkspaceAction.remove,
          label: l10n.removeCourseAction,
          icon: AppIcons.trash,
          isDestructive: true,
        )
      else
        AppPopupMenuItem<_WorkspaceAction>(
          itemKey: const Key('workspace_menu_leave'),
          value: _WorkspaceAction.leave,
          label: l10n.leaveCourseAction,
          icon: AppIcons.leaveCourse,
          isDestructive: true,
        ),
    ];

    return [
      AppPopupMenu<_WorkspaceAction>(
        key: const Key('workspace_actions_menu'),
        tooltip: l10n.courseWorkspaceTitle,
        showTriggerBackground: false,
        items: menuItems,
        onSelected: (action) {
          if (state.isLeaving) return;
          switch (action) {
            case _WorkspaceAction.info:
              _openInfoSheet(course);
            case _WorkspaceAction.settings:
              _openSettingsSheet(course);
            case _WorkspaceAction.leave:
              _confirmLeaveCourse(course);
            case _WorkspaceAction.remove:
              _openRemoveSheet(course);
          }
        },
      ),
    ];
  }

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
            prev.course?.allowWaitlist != curr.course?.allowWaitlist,
        listener: (context, state) {
          if (state.course != null && _peopleBloc != null) {
            _peopleBloc.add(
              CoursePeopleAllowWaitlistSynced(state.course!.allowWaitlist),
            );
          }
          if (state.activeTab == CourseWorkspaceTab.announcements &&
              _announcementsBloc != null &&
              _announcementsBloc.state.status == AnnouncementsStatus.initial) {
            _announcementsBloc.add(const AnnouncementsLoadRequested());
          } else if (state.activeTab == CourseWorkspaceTab.content &&
              _contentBloc != null &&
              _contentBloc.state.status == CourseContentStatus.initial) {
            _contentBloc.add(const CourseContentLoadRequested());
          } else if (state.activeTab == CourseWorkspaceTab.people &&
              _peopleBloc != null &&
              !_didTriggerPeopleLoad) {
            _didTriggerPeopleLoad = true;
            _peopleBloc.add(
              CoursePeopleLoadRequested(
                allowWaitlist: state.course?.allowWaitlist ?? false,
              ),
            );
          } else if (state.activeTab == CourseWorkspaceTab.attendance &&
              _attendanceBloc != null &&
              state.course != null &&
              !_didTriggerAttendanceLoad) {
            _didTriggerAttendanceLoad = true;
            _attendanceBloc.add(
              CourseAttendanceLoadRequested(
                isStudentView: AttendanceUiHelper.isStudentView(state.course!),
              ),
            );
          }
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

          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(context, state.actionError!);
            _bloc.add(const CourseWorkspaceFeedbackCleared());
          }
        },
        builder: (context, state) {
          final shell = FeatureSubScreenShell(
            enableScroll: false,
            title: state.course?.courseName ?? l10n.courseWorkspaceTitle,
            titleIcon: AppIcons.coursesFill,
            leadingActions: _buildAppBarActions(context, state),
            floatingActionButton: _buildFloatingActionButton(state),
            body: _buildBody(context, state),
          );
          final vaultCubit = _offlineVaultCubit;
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
          message: state.actionError ?? l10n.unexpectedError,
          actionText: l10n.retry,
          onAction: () =>
              _bloc.add(const CourseWorkspaceLoadRequested(forceRefresh: true)),
        ),
      );
    }

    final course = state.course!;
    final Widget? tabSliver = _buildActiveTabSliver(
      context,
      course: course,
      activeTab: state.activeTab,
      l10n: l10n,
    );
    final vaultCubit = _offlineVaultCubit;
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

    return AnimatedOpacity(
      opacity: state.isLeaving ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: state.isLeaving,
        child: CourseWorkspaceTabCountsBuilder(
          announcementsBloc: _announcementsBloc,
          contentBloc: _contentBloc,
          peopleBloc: _peopleBloc,
          attendanceBloc: _attendanceBloc,
          builder: (context, tabCounts) => AdaptiveLayoutManager(
            mobileLayout: (_) => CourseWorkspaceMobileLayout(
              course: course,
              activeTab: state.activeTab,
              onTabSelected: _selectTab,
              onRefresh: _handleRefresh,
              mediaUrlResolver: _mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: _scrollCoordinator.verticalController,
              tabBarScrollController: _scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
            ),
            tabletLayout: (_) => CourseWorkspaceTabletLayout(
              course: course,
              activeTab: state.activeTab,
              onTabSelected: _selectTab,
              onRefresh: _handleRefresh,
              mediaUrlResolver: _mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: _scrollCoordinator.verticalController,
              tabBarScrollController: _scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
            ),
            desktopLayout: (_) => CourseWorkspaceDesktopLayout(
              course: course,
              activeTab: state.activeTab,
              onTabSelected: _selectTab,
              onRefresh: _handleRefresh,
              mediaUrlResolver: _mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: _scrollCoordinator.verticalController,
              tabBarScrollController: _scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildActiveTabSliver(
    BuildContext context, {
    required CourseDetail course,
    required CourseWorkspaceTab activeTab,
    required AppLocalizations l10n,
  }) {
    if (activeTab == CourseWorkspaceTab.announcements &&
        _announcementsBloc != null) {
      return AnnouncementsTabSliver(
        course: course,
        bloc: _announcementsBloc,
        pickAttachments: widget.pickAnnouncementAttachments,
        commentsCubitBuilder: widget.announcementCommentsCubitBuilder,
        onOpenAttachmentOverride: widget.onOpenAttachmentOverride,
        onOpenMediaOverride: widget.onOpenMediaOverride,
        onAccessRevoked: () {
          if (!mounted) return;
          SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
          _exitWorkspace();
        },
      );
    }
    if (activeTab == CourseWorkspaceTab.content && _contentBloc != null) {
      return ContentTabSliver(
        course: course,
        bloc: _contentBloc,
        pickMaterialFile: widget.pickMaterialFile,
        onOpenAttachmentOverride: widget.onOpenAttachmentOverride,
        onOpenMediaOverride: widget.onOpenMediaOverride,
        onAccessRevoked: () {
          if (!mounted) return;
          SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
          _exitWorkspace();
        },
      );
    }
    if (activeTab == CourseWorkspaceTab.people && _peopleBloc != null) {
      return PeopleTabSliver(
        course: course,
        bloc: _peopleBloc,
        currentUserId: _currentUserId,
        mediaUrlResolver: _mediaUrlResolver,
        onAccessRevoked: () {
          if (!mounted) return;
          SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
          _exitWorkspace();
        },
      );
    }
    if (activeTab == CourseWorkspaceTab.attendance && _attendanceBloc != null) {
      return AttendanceTabSliver(
        course: course,
        bloc: _attendanceBloc,
        lifecycleNotifier: _lifecycleNotifier,
        cameraScannerBuilder: widget.attendanceCameraScannerBuilder,
        onAccessRevoked: () {
          if (!mounted) return;
          SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
          _exitWorkspace();
        },
      );
    }
    return null;
  }

  Widget? _buildFloatingActionButton(CourseWorkspaceState state) {
    final course = state.course;
    if (course == null) return null;

    if (state.activeTab == CourseWorkspaceTab.announcements &&
        _announcementsBloc != null &&
        AnnouncementUiHelper.canManageAnnouncements(course)) {
      return Builder(
        builder: (btnCtx) => AppFloatingActionButton.single(
          key: const Key('announcements_workspace_fab'),
          heroTag: 'course_announcements_fab',
          tooltip: btnCtx.l10n.announcementNewTitle,
          icon: AppIcons.add,
          onPressed: () => AnnouncementEditorSheet.show(
            btnCtx,
            courseId: course.courseId,
            bloc: _announcementsBloc,
            pickAttachments: widget.pickAnnouncementAttachments,
          ),
        ),
      );
    }

    if (state.activeTab == CourseWorkspaceTab.content &&
        _contentBloc != null &&
        ContentUiHelper.canManageContent(course)) {
      return ContentFabMenu(
        contentBloc: _contentBloc,
        pickMaterialFile: widget.pickMaterialFile,
      );
    }

    if (state.activeTab == CourseWorkspaceTab.attendance &&
        _attendanceBloc != null) {
      if (AttendanceUiHelper.canManageAttendance(course)) {
        return Builder(
          builder: (btnCtx) => AppFloatingActionButton.single(
            key: const Key('attendance_generate_qr_fab'),
            heroTag: 'course_attendance_generate_fab',
            tooltip: btnCtx.l10n.attendanceGenerateQrAction,
            icon: AppIcons.qrCode,
            onPressed: () => AttendanceGenerateQrSheet.showAndDisplayQr(
              btnCtx,
              bloc: _attendanceBloc,
              courseId: course.courseId,
              existingTopicNames: _attendanceBloc.state.topics
                  .map((t) => t.topicName)
                  .toList(growable: false),
            ),
          ),
        );
      }
      if (AttendanceUiHelper.canCheckIn(course)) {
        return Builder(
          builder: (btnCtx) => AppFloatingActionButton.single(
            key: const Key('attendance_checkin_fab'),
            heroTag: 'course_attendance_checkin_fab',
            tooltip: btnCtx.l10n.attendanceCheckInAction,
            icon: AppIcons.qrScanner,
            onPressed: () => AttendanceCheckInSheet.showAndCheckIn(
              btnCtx,
              bloc: _attendanceBloc,
              courseId: course.courseId,
              lifecycleNotifier: _lifecycleNotifier,
              cameraScannerBuilder: widget.attendanceCameraScannerBuilder,
            ),
          ),
        );
      }
    }

    return null;
  }
}
