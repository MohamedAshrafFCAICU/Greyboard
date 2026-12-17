import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/announcements_state.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_state.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_state.dart';
import '../bloc/course_calendar_bloc.dart';
import '../bloc/course_calendar_state.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_state.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_state.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_live_sessions_state.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_people_state.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_state.dart';

/// Reactively computes live tab pill counts & active-live indicator from
/// seeded/loaded workspace BLoCs with zero extra network `GET` requests.
class CourseWorkspaceTabCountsBuilder extends StatelessWidget {
  final AnnouncementsBloc? announcementsBloc;
  final ClassworkBloc? classworkBloc;
  final CourseQuizzesBloc? quizzesBloc;
  final CourseContentBloc? contentBloc;
  final CoursePeopleBloc? peopleBloc;
  final CourseAttendanceBloc? attendanceBloc;
  final CourseCalendarBloc? calendarBloc;
  final CourseGradesBloc? gradesBloc;
  final CourseLiveSessionsBloc? liveSessionsBloc;
  final Widget Function(
    BuildContext context,
    Map<CourseWorkspaceTab, int> tabCounts,
    bool hasActiveLiveSession,
  )
  builder;

  const CourseWorkspaceTabCountsBuilder({
    super.key,
    this.announcementsBloc,
    this.classworkBloc,
    this.quizzesBloc,
    this.contentBloc,
    this.peopleBloc,
    this.attendanceBloc,
    this.calendarBloc,
    this.gradesBloc,
    this.liveSessionsBloc,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildWithLiveSessions(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final lsBloc = liveSessionsBloc;
      if (lsBloc == null) return builder(ctx, counts, false);
      return BlocBuilder<CourseLiveSessionsBloc, CourseLiveSessionsState>(
        bloc: lsBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.sessions.length != curr.sessions.length ||
            prev.hasActiveLiveSession != curr.hasActiveLiveSession,
        builder: (context, lsState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (lsState.hasVisibleContent) {
            next[CourseWorkspaceTab.liveSessions] = lsState.sessions.length;
          }
          return builder(
            context,
            Map<CourseWorkspaceTab, int>.unmodifiable(next),
            lsState.hasActiveLiveSession,
          );
        },
      );
    }

    Widget buildWithGrades(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final gBloc = gradesBloc;
      if (gBloc == null) return buildWithLiveSessions(ctx, counts);
      return BlocBuilder<CourseGradesBloc, CourseGradesState>(
        bloc: gBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.badgeCount != curr.badgeCount,
        builder: (context, gState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (gState.hasVisibleContent) {
            next[CourseWorkspaceTab.grades] = gState.badgeCount;
          }
          return buildWithLiveSessions(context, next);
        },
      );
    }

    Widget buildWithCalendar(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final calBloc = calendarBloc;
      if (calBloc == null) return buildWithGrades(ctx, counts);
      return BlocBuilder<CourseCalendarBloc, CourseCalendarState>(
        bloc: calBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.events.length != curr.events.length,
        builder: (context, calState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (calState.hasVisibleContent) {
            next[CourseWorkspaceTab.calendar] = calState.events.length;
          }
          return buildWithGrades(context, next);
        },
      );
    }

    Widget buildWithAttendance(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final attBloc = attendanceBloc;
      if (attBloc == null) return buildWithCalendar(ctx, counts);
      return BlocBuilder<CourseAttendanceBloc, CourseAttendanceState>(
        bloc: attBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.badgeCount != curr.badgeCount,
        builder: (context, attState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (attState.hasVisibleContent) {
            next[CourseWorkspaceTab.attendance] = attState.badgeCount;
          }
          return buildWithCalendar(context, next);
        },
      );
    }

    Widget buildWithPeople(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final pBloc = peopleBloc;
      if (pBloc == null) return buildWithAttendance(ctx, counts);
      return BlocBuilder<CoursePeopleBloc, CoursePeopleState>(
        bloc: pBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            (prev.instructors.length + prev.students.length) !=
                (curr.instructors.length + curr.students.length),
        builder: (context, pState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (pState.hasVisibleContent) {
            next[CourseWorkspaceTab.people] =
                pState.instructors.length + pState.students.length;
          }
          return buildWithAttendance(context, next);
        },
      );
    }

    Widget buildWithContent(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final cBloc = contentBloc;
      if (cBloc == null) return buildWithPeople(ctx, counts);
      return BlocBuilder<CourseContentBloc, CourseContentState>(
        bloc: cBloc,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.modules.length != curr.modules.length,
        builder: (context, cState) {
          final next = Map<CourseWorkspaceTab, int>.of(counts);
          if (cState.hasVisibleContent) {
            next[CourseWorkspaceTab.content] = cState.modules.length;
          }
          return buildWithPeople(context, next);
        },
      );
    }

    Widget buildWithClasswork(
      BuildContext ctx,
      Map<CourseWorkspaceTab, int> counts,
    ) {
      final cwBloc = classworkBloc;
      final qBloc = quizzesBloc;
      if (cwBloc == null && qBloc == null) {
        return buildWithContent(ctx, counts);
      }
      if (cwBloc != null && qBloc == null) {
        return BlocBuilder<ClassworkBloc, ClassworkState>(
          bloc: cwBloc,
          buildWhen: (prev, curr) =>
              prev.hasVisibleContent != curr.hasVisibleContent ||
              prev.assignments.length != curr.assignments.length,
          builder: (context, cwState) {
            final next = Map<CourseWorkspaceTab, int>.of(counts);
            if (cwState.hasVisibleContent) {
              next[CourseWorkspaceTab.classwork] = cwState.assignments.length;
            }
            return buildWithContent(context, next);
          },
        );
      }
      if (cwBloc == null && qBloc != null) {
        return BlocBuilder<CourseQuizzesBloc, CourseQuizzesState>(
          bloc: qBloc,
          buildWhen: (prev, curr) =>
              prev.hasVisibleContent != curr.hasVisibleContent ||
              prev.quizzes.length != curr.quizzes.length,
          builder: (context, qState) {
            final next = Map<CourseWorkspaceTab, int>.of(counts);
            if (qState.hasVisibleContent) {
              next[CourseWorkspaceTab.classwork] = qState.quizzes.length;
            }
            return buildWithContent(context, next);
          },
        );
      }
      return BlocBuilder<ClassworkBloc, ClassworkState>(
        bloc: cwBloc!,
        buildWhen: (prev, curr) =>
            prev.hasVisibleContent != curr.hasVisibleContent ||
            prev.assignments.length != curr.assignments.length,
        builder: (context, cwState) {
          return BlocBuilder<CourseQuizzesBloc, CourseQuizzesState>(
            bloc: qBloc!,
            buildWhen: (prev, curr) =>
                prev.hasVisibleContent != curr.hasVisibleContent ||
                prev.quizzes.length != curr.quizzes.length,
            builder: (ctx, qState) {
              final next = Map<CourseWorkspaceTab, int>.of(counts);
              if (cwState.hasVisibleContent || qState.hasVisibleContent) {
                next[CourseWorkspaceTab.classwork] =
                    (cwState.hasVisibleContent
                        ? cwState.assignments.length
                        : 0) +
                    (qState.hasVisibleContent ? qState.quizzes.length : 0);
              }
              return buildWithContent(ctx, next);
            },
          );
        },
      );
    }

    final aBloc = announcementsBloc;
    if (aBloc == null) {
      return buildWithClasswork(context, const <CourseWorkspaceTab, int>{});
    }
    return BlocBuilder<AnnouncementsBloc, AnnouncementsState>(
      bloc: aBloc,
      buildWhen: (prev, curr) =>
          prev.hasVisibleContent != curr.hasVisibleContent ||
          prev.announcements.length != curr.announcements.length,
      builder: (context, aState) {
        final next = <CourseWorkspaceTab, int>{};
        if (aState.hasVisibleContent) {
          next[CourseWorkspaceTab.announcements] = aState.announcements.length;
        }
        return buildWithClasswork(context, next);
      },
    );
  }
}
