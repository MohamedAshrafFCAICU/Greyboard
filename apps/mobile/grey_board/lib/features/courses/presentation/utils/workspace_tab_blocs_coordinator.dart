import '../../../../core/di/injection_container.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/announcements_event.dart';
import '../bloc/announcements_state.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../bloc/course_calendar_bloc.dart';
import '../bloc/course_calendar_event.dart';
import '../bloc/course_calendar_state.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_live_sessions_event.dart';
import '../bloc/course_live_sessions_state.dart';
import '../bloc/course_offline_vault_cubit.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_people_event.dart';
import '../bloc/course_people_state.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_event.dart';
import '../bloc/course_quizzes_state.dart';
import '../bloc/course_workspace_bloc.dart';
import '../bloc/course_workspace_event.dart';
import '../bloc/course_workspace_state.dart';
import '../utils/attendance_ui_helper.dart';
import '../utils/grades_ui_helper.dart';

/// Owns workspace tab BLoC/Cubit resolution, lazy tab loading, pull-to-refresh
/// fan-out, and disposal on behalf of [CourseWorkspaceScreen].
class WorkspaceTabBlocsCoordinator {
  final AnnouncementsBloc? announcementsBloc;
  final bool _ownsAnnouncementsBloc;
  final ClassworkBloc? classworkBloc;
  final bool _ownsClassworkBloc;
  final CourseQuizzesBloc? quizzesBloc;
  final bool _ownsQuizzesBloc;
  final CourseContentBloc? contentBloc;
  final bool _ownsContentBloc;
  final CourseOfflineVaultCubit? offlineVaultCubit;
  final bool _ownsOfflineVaultCubit;
  final CoursePeopleBloc? peopleBloc;
  final bool _ownsPeopleBloc;
  final CourseAttendanceBloc? attendanceBloc;
  final bool _ownsAttendanceBloc;
  final CourseCalendarBloc? calendarBloc;
  final bool _ownsCalendarBloc;
  final CourseGradesBloc? gradesBloc;
  final bool _ownsGradesBloc;
  final CourseLiveSessionsBloc? liveSessionsBloc;
  final bool _ownsLiveSessionsBloc;

  bool _didTriggerClassworkLoad = false;
  bool _didTriggerPeopleLoad = false;
  bool _didTriggerAttendanceLoad = false;
  bool _didTriggerCalendarLoad = false;
  bool _didTriggerLiveSessionsLoad = false;

  WorkspaceTabBlocsCoordinator._(
    this._ownsAnnouncementsBloc,
    this._ownsClassworkBloc,
    this._ownsQuizzesBloc,
    this._ownsContentBloc,
    this._ownsOfflineVaultCubit,
    this._ownsPeopleBloc,
    this._ownsAttendanceBloc,
    this._ownsCalendarBloc,
    this._ownsGradesBloc,
    this._ownsLiveSessionsBloc, {
    required this.announcementsBloc,
    required this.classworkBloc,
    required this.quizzesBloc,
    required this.contentBloc,
    required this.offlineVaultCubit,
    required this.peopleBloc,
    required this.attendanceBloc,
    required this.calendarBloc,
    required this.gradesBloc,
    required this.liveSessionsBloc,
  });

  /// Resolves tab BLoCs once in `initState` using injected test overrides or `sl`.
  factory WorkspaceTabBlocsCoordinator.resolve({
    required String courseId,
    required CourseDetail? seededCourse,
    AnnouncementsBloc? announcementsBlocOverride,
    ClassworkBloc? classworkBlocOverride,
    CourseQuizzesBloc? quizzesBlocOverride,
    CourseContentBloc? contentBlocOverride,
    CourseOfflineVaultCubit? offlineVaultCubitOverride,
    CoursePeopleBloc? peopleBlocOverride,
    CourseAttendanceBloc? attendanceBlocOverride,
    CourseCalendarBloc? calendarBlocOverride,
    CourseGradesBloc? gradesBlocOverride,
    CourseLiveSessionsBloc? liveSessionsBlocOverride,
  }) {
    T? resolveBloc<T extends Object>(T? override, T Function() create) {
      if (override != null) return override;
      if (sl.isRegistered<T>()) return create();
      return null;
    }

    final ann = resolveBloc<AnnouncementsBloc>(
      announcementsBlocOverride,
      () => sl<AnnouncementsBloc>(
        param1: AnnouncementsBlocParams(courseId: courseId),
      ),
    );
    final classwork = resolveBloc<ClassworkBloc>(
      classworkBlocOverride,
      () => sl<ClassworkBloc>(param1: ClassworkBlocParams(courseId: courseId)),
    );
    final quizzes = resolveBloc<CourseQuizzesBloc>(
      quizzesBlocOverride,
      () => sl<CourseQuizzesBloc>(
        param1: CourseQuizzesBlocParams(courseId: courseId),
      ),
    );
    final content = resolveBloc<CourseContentBloc>(
      contentBlocOverride,
      () => sl<CourseContentBloc>(
        param1: CourseContentBlocParams(courseId: courseId),
      ),
    );
    final vault = resolveBloc<CourseOfflineVaultCubit>(
      offlineVaultCubitOverride,
      () => sl<CourseOfflineVaultCubit>(
        param1: CourseOfflineVaultCubitParams(courseId: courseId),
      ),
    );
    final people = resolveBloc<CoursePeopleBloc>(
      peopleBlocOverride,
      () => sl<CoursePeopleBloc>(
        param1: CoursePeopleBlocParams(courseId: courseId),
      ),
    );
    final attendance = resolveBloc<CourseAttendanceBloc>(
      attendanceBlocOverride,
      () => sl<CourseAttendanceBloc>(
        param1: CourseAttendanceBlocParams(
          courseId: courseId,
          isStudentView: seededCourse != null
              ? AttendanceUiHelper.isStudentView(seededCourse)
              : null,
        ),
      ),
    );
    final calendar = resolveBloc<CourseCalendarBloc>(
      calendarBlocOverride,
      () => sl<CourseCalendarBloc>(
        param1: CourseCalendarBlocParams(courseId: courseId),
      ),
    );
    final grades = resolveBloc<CourseGradesBloc>(
      gradesBlocOverride,
      () => sl<CourseGradesBloc>(
        param1: CourseGradesBlocParams(
          courseId: courseId,
          isStudentView: seededCourse != null
              ? GradesUiHelper.isStudentView(seededCourse)
              : null,
        ),
      ),
    );
    final liveSessions = resolveBloc<CourseLiveSessionsBloc>(
      liveSessionsBlocOverride,
      () => sl<CourseLiveSessionsBloc>(
        param1: CourseLiveSessionsBlocParams(courseId: courseId),
      ),
    );

    return WorkspaceTabBlocsCoordinator._(
      announcementsBlocOverride == null && ann != null,
      classworkBlocOverride == null && classwork != null,
      quizzesBlocOverride == null && quizzes != null,
      contentBlocOverride == null && content != null,
      offlineVaultCubitOverride == null && vault != null,
      peopleBlocOverride == null && people != null,
      attendanceBlocOverride == null && attendance != null,
      calendarBlocOverride == null && calendar != null,
      gradesBlocOverride == null && grades != null,
      liveSessionsBlocOverride == null && liveSessions != null,
      announcementsBloc: ann,
      classworkBloc: classwork,
      quizzesBloc: quizzes,
      contentBloc: content,
      offlineVaultCubit: vault,
      peopleBloc: people,
      attendanceBloc: attendance,
      calendarBloc: calendar,
      gradesBloc: grades,
      liveSessionsBloc: liveSessions,
    );
  }

  void syncCourseMetadata(CourseDetail? course) {
    if (course != null && peopleBloc != null) {
      peopleBloc!.add(CoursePeopleAllowWaitlistSynced(course.allowWaitlist));
    }
  }

  void ensureLoadedForTab(
    CourseWorkspaceTab tab, {
    required CourseDetail? course,
  }) {
    if (tab == CourseWorkspaceTab.announcements &&
        announcementsBloc != null &&
        announcementsBloc!.state.status == AnnouncementsStatus.initial) {
      announcementsBloc!.add(const AnnouncementsLoadRequested());
    } else if (tab == CourseWorkspaceTab.classwork &&
        !_didTriggerClassworkLoad) {
      _didTriggerClassworkLoad = true;
      classworkBloc?.add(const ClassworkLoadRequested());
      quizzesBloc?.add(const CourseQuizzesLoadRequested());
    } else if (tab == CourseWorkspaceTab.content &&
        contentBloc != null &&
        contentBloc!.state.status == CourseContentStatus.initial) {
      contentBloc!.add(const CourseContentLoadRequested());
    } else if (tab == CourseWorkspaceTab.people &&
        peopleBloc != null &&
        !_didTriggerPeopleLoad) {
      _didTriggerPeopleLoad = true;
      peopleBloc!.add(
        CoursePeopleLoadRequested(
          allowWaitlist: course?.allowWaitlist ?? false,
        ),
      );
    } else if (tab == CourseWorkspaceTab.attendance &&
        attendanceBloc != null &&
        course != null &&
        !_didTriggerAttendanceLoad) {
      _didTriggerAttendanceLoad = true;
      attendanceBloc!.add(
        CourseAttendanceLoadRequested(
          isStudentView: AttendanceUiHelper.isStudentView(course),
        ),
      );
    } else if (tab == CourseWorkspaceTab.calendar &&
        calendarBloc != null &&
        !_didTriggerCalendarLoad) {
      _didTriggerCalendarLoad = true;
      calendarBloc!.add(const CourseCalendarLoadRequested());
    } else if (tab == CourseWorkspaceTab.grades &&
        gradesBloc != null &&
        course != null &&
        gradesBloc!.state.status != CourseGradesStatus.loading &&
        !gradesBloc!.state.isRefreshing) {
      gradesBloc!.add(
        CourseGradesLoadRequested(
          isStudentView: GradesUiHelper.isStudentView(course),
        ),
      );
    } else if (tab == CourseWorkspaceTab.liveSessions &&
        liveSessionsBloc != null &&
        !_didTriggerLiveSessionsLoad) {
      _didTriggerLiveSessionsLoad = true;
      liveSessionsBloc!.add(const CourseLiveSessionsLoadRequested());
    }
  }

  Future<void> refreshActiveTab({
    required CourseWorkspaceBloc workspaceBloc,
    required CourseWorkspaceTab activeTab,
    required CourseDetail? course,
  }) async {
    final ann = announcementsBloc;
    final classwork = classworkBloc;
    final quizzes = quizzesBloc;
    final content = contentBloc;
    final people = peopleBloc;
    final attendance = attendanceBloc;
    final calendar = calendarBloc;
    final grades = gradesBloc;
    final liveSessions = liveSessionsBloc;

    final activeClassworkSegment =
        classwork?.state.activeSegment ?? ClassworkSegment.assignments;
    final refreshAnnouncements =
        ann != null && activeTab == CourseWorkspaceTab.announcements;
    final refreshClasswork =
        classwork != null &&
        activeTab == CourseWorkspaceTab.classwork &&
        activeClassworkSegment == ClassworkSegment.assignments;
    final refreshQuizzes =
        quizzes != null &&
        activeTab == CourseWorkspaceTab.classwork &&
        activeClassworkSegment == ClassworkSegment.quizzes;
    final refreshContent =
        content != null && activeTab == CourseWorkspaceTab.content;
    final refreshPeople =
        people != null && activeTab == CourseWorkspaceTab.people;
    final refreshAttendance =
        attendance != null &&
        activeTab == CourseWorkspaceTab.attendance &&
        course != null;
    final refreshCalendar =
        calendar != null && activeTab == CourseWorkspaceTab.calendar;
    final refreshGrades =
        grades != null &&
        activeTab == CourseWorkspaceTab.grades &&
        course != null;
    final refreshLiveSessions =
        liveSessions != null && activeTab == CourseWorkspaceTab.liveSessions;

    workspaceBloc.add(const CourseWorkspaceLoadRequested(forceRefresh: true));
    if (refreshAnnouncements) {
      ann.add(const AnnouncementsLoadRequested(forceRefresh: true));
    }
    if (refreshClasswork) {
      classwork.add(const ClassworkLoadRequested(forceRefresh: true));
    }
    if (refreshQuizzes) {
      quizzes.add(const CourseQuizzesLoadRequested(forceRefresh: true));
    }
    if (refreshContent) {
      content.add(const CourseContentLoadRequested(forceRefresh: true));
    }
    if (refreshPeople) {
      people.add(
        CoursePeopleLoadRequested(
          allowWaitlist: course?.allowWaitlist ?? false,
          forceRefresh: true,
        ),
      );
    }
    if (refreshAttendance) {
      attendance.add(
        CourseAttendanceLoadRequested(
          isStudentView: AttendanceUiHelper.isStudentView(course),
          forceRefresh: true,
        ),
      );
    }
    if (refreshCalendar) {
      calendar.add(const CourseCalendarLoadRequested(forceRefresh: true));
    }
    if (refreshGrades) {
      grades.add(
        CourseGradesLoadRequested(
          isStudentView: GradesUiHelper.isStudentView(course),
          forceRefresh: true,
        ),
      );
    }
    if (refreshLiveSessions) {
      liveSessions.add(
        const CourseLiveSessionsLoadRequested(forceRefresh: true),
      );
    }

    await Future.wait([
      workspaceBloc.stream.firstWhere(
        (s) => !s.isRefreshing && s.status != CourseWorkspaceStatus.loading,
      ),
      if (refreshAnnouncements)
        ann.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != AnnouncementsStatus.loading,
        ),
      if (refreshClasswork)
        classwork.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != ClassworkStatus.loading,
        ),
      if (refreshQuizzes)
        quizzes.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseQuizzesStatus.loading,
        ),
      if (refreshContent)
        content.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseContentStatus.loading,
        ),
      if (refreshPeople)
        people.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CoursePeopleStatus.loading,
        ),
      if (refreshAttendance)
        attendance.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseAttendanceStatus.loading,
        ),
      if (refreshCalendar)
        calendar.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseCalendarStatus.loading,
        ),
      if (refreshGrades)
        grades.stream.firstWhere(
          (s) => !s.isRefreshing && s.status != CourseGradesStatus.loading,
        ),
      if (refreshLiveSessions)
        liveSessions.stream.firstWhere(
          (s) =>
              !s.isRefreshing && s.status != CourseLiveSessionsStatus.loading,
        ),
    ]);
  }

  void dispose() {
    if (_ownsAnnouncementsBloc) announcementsBloc?.close();
    if (_ownsClassworkBloc) classworkBloc?.close();
    if (_ownsQuizzesBloc) quizzesBloc?.close();
    if (_ownsContentBloc) contentBloc?.close();
    if (_ownsOfflineVaultCubit) offlineVaultCubit?.close();
    if (_ownsPeopleBloc) peopleBloc?.close();
    if (_ownsAttendanceBloc) attendanceBloc?.close();
    if (_ownsCalendarBloc) calendarBloc?.close();
    if (_ownsGradesBloc) gradesBloc?.close();
    if (_ownsLiveSessionsBloc) liveSessionsBloc?.close();
  }
}
