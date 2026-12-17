import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/announcement_comments_cubit.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../bloc/course_workspace_state.dart';
import '../widgets/announcement_editor_sheet.dart';
import '../widgets/announcements_tab_sliver.dart';
import '../widgets/assignment_editor_sheet.dart';
import '../widgets/attendance_check_in_sheet.dart';
import '../widgets/attendance_generate_qr_sheet.dart';
import '../widgets/attendance_tab_sliver.dart';
import '../widgets/classwork_tab_sliver.dart';
import '../widgets/components/course_workspace_desktop_layout.dart';
import '../widgets/components/course_workspace_mobile_layout.dart';
import '../widgets/components/course_workspace_tablet_layout.dart';
import '../widgets/content_fab_menu.dart';
import '../widgets/content_tab_sliver.dart';
import '../widgets/course_calendar_editor_sheet.dart';
import '../widgets/course_calendar_tab_sliver.dart';
import '../widgets/course_workspace_tab_counts_builder.dart';
import '../widgets/create_live_session_sheet.dart';
import '../widgets/grade_import_sheet.dart';
import '../widgets/grades_tab_sliver.dart';
import '../widgets/live_sessions_tab_sliver.dart';
import '../widgets/material_upload_sheet.dart';
import '../widgets/people_tab_sliver.dart';
import '../widgets/quiz_editor_draft.dart';
import '../widgets/quiz_editor_sheet.dart';
import 'announcement_ui_helper.dart';
import 'attendance_ui_helper.dart';
import 'classwork_ui_helper.dart';
import 'content_ui_helper.dart';
import 'course_calendar_ui_helper.dart';
import 'grades_ui_helper.dart';
import 'live_session_ui_helper.dart';
import 'quiz_ui_helper.dart';
import 'workspace_scroll_coordinator.dart';
import 'workspace_tab_blocs_coordinator.dart';

enum WorkspaceHeaderAction { info, settings, archive, unarchive, leave, remove }

/// Pure switchboard building the active workspace tab sliver, contextual FAB,
/// and header overflow menu for [CourseWorkspaceScreen].
class CourseWorkspaceTabRouter {
  const CourseWorkspaceTabRouter._();

  static List<Widget> buildAppBarActions(
    BuildContext context, {
    required CourseWorkspaceState state,
    required ValueChanged<WorkspaceHeaderAction> onActionSelected,
  }) {
    final course = state.course;
    if (course == null) return const [];
    final l10n = context.l10n;

    final menuItems = <AppPopupMenuItem<WorkspaceHeaderAction>>[
      AppPopupMenuItem<WorkspaceHeaderAction>(
        itemKey: const Key('workspace_menu_info'),
        value: WorkspaceHeaderAction.info,
        label: l10n.courseInfoAction,
        icon: AppIcons.statusInfo,
      ),
      if (course.isCreator && !course.isArchived)
        AppPopupMenuItem<WorkspaceHeaderAction>(
          itemKey: const Key('workspace_menu_settings'),
          value: WorkspaceHeaderAction.settings,
          label: l10n.courseSettingsAction,
          icon: AppIcons.settingsFill,
        ),
      if (course.isCreator && !course.isArchived)
        AppPopupMenuItem<WorkspaceHeaderAction>(
          itemKey: const Key('workspace_menu_archive'),
          value: WorkspaceHeaderAction.archive,
          label: l10n.courseArchiveAction,
          icon: AppIcons.archivedFill,
        ),
      if (course.isCreator && course.isArchived)
        AppPopupMenuItem<WorkspaceHeaderAction>(
          itemKey: const Key('workspace_menu_unarchive'),
          value: WorkspaceHeaderAction.unarchive,
          label: l10n.courseUnarchiveAction,
          icon: AppIcons.unarchive,
        ),
      if (course.isCreator)
        AppPopupMenuItem<WorkspaceHeaderAction>(
          itemKey: const Key('workspace_menu_remove'),
          value: WorkspaceHeaderAction.remove,
          label: l10n.removeCourseAction,
          icon: AppIcons.trash,
          isDestructive: true,
        )
      else
        AppPopupMenuItem<WorkspaceHeaderAction>(
          itemKey: const Key('workspace_menu_leave'),
          value: WorkspaceHeaderAction.leave,
          label: l10n.leaveCourseAction,
          icon: AppIcons.leaveCourse,
          isDestructive: true,
        ),
    ];

    return [
      AppPopupMenu<WorkspaceHeaderAction>(
        key: const Key('workspace_actions_menu'),
        tooltip: l10n.courseWorkspaceTitle,
        showTriggerBackground: false,
        items: menuItems,
        onSelected: (action) {
          if (state.isLeaving || state.isArchiving) return;
          onActionSelected(action);
        },
      ),
    ];
  }

  static Widget? buildActiveTabSliver(
    BuildContext context, {
    required CourseDetail course,
    required CourseWorkspaceTab activeTab,
    required AppLocalizations l10n,
    required WorkspaceTabBlocsCoordinator coordinator,
    required String? currentUserId,
    String? currentUserFullName,
    required MediaUrlResolver mediaUrlResolver,
    required AppLifecycleNotifier? lifecycleNotifier,
    required AnnouncementAttachmentPickerCallback? pickAnnouncementAttachments,
    AnnouncementAttachmentPickerCallback? pickClassworkAttachments,
    QuizQuestionImagePickCallback? pickQuizQuestionImage,
    required AnnouncementCommentsCubit Function(CourseAnnouncement)?
    commentsCubitBuilder,
    required ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride,
    required ValueChanged<MediaPlayerArgs>? onOpenMediaOverride,
    required ContentFilePickerCallback? pickMaterialFile,
    required AttendanceCameraScannerBuilder? attendanceCameraScannerBuilder,
    GradebookPickExcelCallback? pickGradebookExcelFile,
    GradebookSaveFileCallback? saveGradebookFileOverride,
    void Function(CourseDetail course, CourseLiveSession session)?
    onOpenLiveRoomOverride,
    required VoidCallback onAccessRevoked,
  }) {
    if (activeTab == CourseWorkspaceTab.announcements &&
        coordinator.announcementsBloc != null) {
      return AnnouncementsTabSliver(
        course: course,
        bloc: coordinator.announcementsBloc!,
        pickAttachments: pickAnnouncementAttachments,
        commentsCubitBuilder: commentsCubitBuilder,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
        onOpenMediaOverride: onOpenMediaOverride,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.classwork &&
        coordinator.classworkBloc != null) {
      return ClassworkTabSliver(
        course: course,
        bloc: coordinator.classworkBloc!,
        quizzesBloc: coordinator.quizzesBloc,
        pickAttachments:
            pickClassworkAttachments ?? pickAnnouncementAttachments,
        pickQuizQuestionImage: pickQuizQuestionImage,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
        onOpenMediaOverride: onOpenMediaOverride,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.content &&
        coordinator.contentBloc != null) {
      return ContentTabSliver(
        course: course,
        bloc: coordinator.contentBloc!,
        pickMaterialFile: pickMaterialFile,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
        onOpenMediaOverride: onOpenMediaOverride,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.people &&
        coordinator.peopleBloc != null) {
      return PeopleTabSliver(
        course: course,
        bloc: coordinator.peopleBloc!,
        currentUserId: currentUserId,
        mediaUrlResolver: mediaUrlResolver,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.calendar &&
        coordinator.calendarBloc != null) {
      return CourseCalendarTabSliver(
        course: course,
        bloc: coordinator.calendarBloc!,
        currentUserId: currentUserId,
        currentUserFullName: currentUserFullName,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.grades &&
        coordinator.gradesBloc != null) {
      return GradesTabSliver(
        course: course,
        bloc: coordinator.gradesBloc!,
        pickExcelFile: pickGradebookExcelFile,
        saveFileOverride: saveGradebookFileOverride,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.attendance &&
        coordinator.attendanceBloc != null) {
      return AttendanceTabSliver(
        course: course,
        bloc: coordinator.attendanceBloc!,
        lifecycleNotifier: lifecycleNotifier,
        cameraScannerBuilder: attendanceCameraScannerBuilder,
        onAccessRevoked: onAccessRevoked,
      );
    }
    if (activeTab == CourseWorkspaceTab.liveSessions &&
        coordinator.liveSessionsBloc != null) {
      return LiveSessionsTabSliver(
        course: course,
        bloc: coordinator.liveSessionsBloc!,
        onOpenRoomOverride: onOpenLiveRoomOverride,
        onAccessRevoked: onAccessRevoked,
      );
    }
    return null;
  }

  static Widget? buildFloatingActionButton({
    required CourseWorkspaceState state,
    required WorkspaceTabBlocsCoordinator coordinator,
    required AnnouncementAttachmentPickerCallback? pickAnnouncementAttachments,
    AnnouncementAttachmentPickerCallback? pickClassworkAttachments,
    QuizQuestionImagePickCallback? pickQuizQuestionImage,
    required ContentFilePickerCallback? pickMaterialFile,
    required AppLifecycleNotifier? lifecycleNotifier,
    required AttendanceCameraScannerBuilder? attendanceCameraScannerBuilder,
    GradebookPickExcelCallback? pickGradebookExcelFile,
    VoidCallback? onAccessRevoked,
  }) {
    final course = state.course;
    if (course == null) return null;

    if (state.activeTab == CourseWorkspaceTab.announcements &&
        coordinator.announcementsBloc != null &&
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
            bloc: coordinator.announcementsBloc!,
            pickAttachments: pickAnnouncementAttachments,
          ),
        ),
      );
    }

    if (state.activeTab == CourseWorkspaceTab.classwork &&
        coordinator.classworkBloc != null) {
      final cwBloc = coordinator.classworkBloc!;
      final qBloc = coordinator.quizzesBloc;
      return BlocBuilder<ClassworkBloc, ClassworkState>(
        bloc: cwBloc,
        buildWhen: (prev, curr) => prev.activeSegment != curr.activeSegment,
        builder: (btnCtx, cwState) {
          if (cwState.activeSegment == ClassworkSegment.assignments &&
              ClassworkUiHelper.canManageAssignments(course)) {
            return AppFloatingActionButton.single(
              key: const Key('classwork_workspace_fab'),
              heroTag: 'course_classwork_fab',
              tooltip: btnCtx.l10n.classworkNewAssignmentAction,
              icon: AppIcons.add,
              onPressed: () => AssignmentEditorSheet.showAndCreate(
                btnCtx,
                courseId: course.courseId,
                bloc: cwBloc,
                pickAttachments:
                    pickClassworkAttachments ?? pickAnnouncementAttachments,
              ),
            );
          }
          if (cwState.activeSegment == ClassworkSegment.quizzes &&
              qBloc != null &&
              QuizUiHelper.canManageQuizzes(course)) {
            return AppFloatingActionButton.single(
              key: const Key('classwork_quizzes_workspace_fab'),
              heroTag: 'course_classwork_quizzes_fab',
              tooltip: btnCtx.l10n.classworkNewQuizAction,
              icon: AppIcons.add,
              onPressed: () => QuizEditorSheet.showAndCreate(
                btnCtx,
                courseId: course.courseId,
                bloc: qBloc,
                pickQuestionImage: pickQuizQuestionImage,
              ),
            );
          }
          return const SizedBox.shrink();
        },
      );
    }

    if (state.activeTab == CourseWorkspaceTab.content &&
        coordinator.contentBloc != null &&
        ContentUiHelper.canManageContent(course)) {
      return ContentFabMenu(
        contentBloc: coordinator.contentBloc!,
        initialIsDownloadable: course.allowDeviceDownload,
        pickMaterialFile: pickMaterialFile,
      );
    }

    if (state.activeTab == CourseWorkspaceTab.calendar &&
        coordinator.calendarBloc != null &&
        CourseCalendarUiHelper.canManageCalendar(course)) {
      final calBloc = coordinator.calendarBloc!;
      return Builder(
        builder: (btnCtx) => AppFloatingActionButton.single(
          key: const Key('course_calendar_workspace_fab'),
          heroTag: 'course_calendar_fab',
          tooltip: btnCtx.l10n.calendarAddEventAction,
          icon: AppIcons.add,
          onPressed: () => CourseCalendarEditorSheet.showAndCreate(
            btnCtx,
            courseId: course.courseId,
            bloc: calBloc,
            initialDate: calBloc.state.selectedDate,
          ),
        ),
      );
    }

    if (state.activeTab == CourseWorkspaceTab.grades &&
        coordinator.gradesBloc != null &&
        GradesUiHelper.canManageGrades(course)) {
      final gBloc = coordinator.gradesBloc!;
      return Builder(
        builder: (btnCtx) => AppFloatingActionButton.single(
          key: const Key('grades_import_fab'),
          heroTag: 'course_grades_fab',
          tooltip: btnCtx.l10n.gradesImportExternalAction,
          icon: AppIcons.importExcel,
          onPressed: () => GradeImportSheet.showAndImport(
            btnCtx,
            bloc: gBloc,
            courseId: course.courseId,
            pickExcelFile: pickGradebookExcelFile,
          ),
        ),
      );
    }

    if (state.activeTab == CourseWorkspaceTab.attendance &&
        coordinator.attendanceBloc != null) {
      final attBloc = coordinator.attendanceBloc!;
      if (AttendanceUiHelper.canManageAttendance(course)) {
        return Builder(
          builder: (btnCtx) => AppFloatingActionButton.single(
            key: const Key('attendance_generate_qr_fab'),
            heroTag: 'course_attendance_generate_fab',
            tooltip: btnCtx.l10n.attendanceGenerateQrAction,
            icon: AppIcons.qrCode,
            onPressed: () => AttendanceGenerateQrSheet.showAndDisplayQr(
              btnCtx,
              bloc: attBloc,
              courseId: course.courseId,
              existingTopicNames: attBloc.state.topics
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
              bloc: attBloc,
              courseId: course.courseId,
              lifecycleNotifier: lifecycleNotifier,
              cameraScannerBuilder: attendanceCameraScannerBuilder,
            ),
          ),
        );
      }
    }

    if (state.activeTab == CourseWorkspaceTab.liveSessions &&
        coordinator.liveSessionsBloc != null &&
        LiveSessionUiHelper.canManageSessions(course)) {
      final lsBloc = coordinator.liveSessionsBloc!;
      return Builder(
        builder: (btnCtx) => AppFloatingActionButton.single(
          key: const Key('live_sessions_workspace_fab'),
          heroTag: 'course_live_sessions_fab',
          tooltip: btnCtx.l10n.liveSessionCreateTitle,
          icon: AppIcons.add,
          onPressed: () => CreateLiveSessionSheet.showAndCreate(
            btnCtx,
            courseId: course.courseId,
            bloc: lsBloc,
            onAccessRevoked: onAccessRevoked,
          ),
        ),
      );
    }

    return null;
  }

  static Widget buildAdaptiveLayouts({
    required CourseDetail course,
    required CourseWorkspaceTab activeTab,
    required ValueChanged<CourseWorkspaceTab> onTabSelected,
    required Future<void> Function() onRefresh,
    required MediaUrlResolver mediaUrlResolver,
    required Widget? tabSliver,
    required Widget? offlineAction,
    required WorkspaceScrollCoordinator scrollCoordinator,
    required WorkspaceTabBlocsCoordinator coordinator,
  }) {
    return CourseWorkspaceTabCountsBuilder(
      announcementsBloc: coordinator.announcementsBloc,
      classworkBloc: coordinator.classworkBloc,
      quizzesBloc: coordinator.quizzesBloc,
      contentBloc: coordinator.contentBloc,
      peopleBloc: coordinator.peopleBloc,
      attendanceBloc: coordinator.attendanceBloc,
      calendarBloc: coordinator.calendarBloc,
      gradesBloc: coordinator.gradesBloc,
      liveSessionsBloc: coordinator.liveSessionsBloc,
      builder: (context, tabCounts, hasActiveLiveSession) =>
          AdaptiveLayoutManager(
            mobileLayout: (_) => CourseWorkspaceMobileLayout(
              course: course,
              activeTab: activeTab,
              onTabSelected: onTabSelected,
              onRefresh: onRefresh,
              mediaUrlResolver: mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: scrollCoordinator.verticalController,
              tabBarScrollController: scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
              hasActiveLiveSession: hasActiveLiveSession,
            ),
            tabletLayout: (_) => CourseWorkspaceTabletLayout(
              course: course,
              activeTab: activeTab,
              onTabSelected: onTabSelected,
              onRefresh: onRefresh,
              mediaUrlResolver: mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: scrollCoordinator.verticalController,
              tabBarScrollController: scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
              hasActiveLiveSession: hasActiveLiveSession,
            ),
            desktopLayout: (_) => CourseWorkspaceDesktopLayout(
              course: course,
              activeTab: activeTab,
              onTabSelected: onTabSelected,
              onRefresh: onRefresh,
              mediaUrlResolver: mediaUrlResolver,
              tabSliverOverride: tabSliver,
              offlineAction: offlineAction,
              scrollController: scrollCoordinator.verticalController,
              tabBarScrollController: scrollCoordinator.tabBarController,
              tabCounts: tabCounts,
              hasActiveLiveSession: hasActiveLiveSession,
            ),
          ),
    );
  }
}
