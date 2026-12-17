import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/course_live_sessions_usecases.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_live_sessions_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_live_sessions_event.dart';
import 'package:grey_board/features/courses/presentation/widgets/live_sessions_tab_sliver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockLiveSessionsRepo extends Mock
    implements ICourseLiveSessionsRepository {}

void main() {
  late _MockLiveSessionsRepo repository;
  late StreamController<CourseLiveSessionsCacheUpdate> updates;
  late StreamController<String> removed;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 20,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
  );
  final studentCourse = creatorCourse.copyWith(
    userRole: CourseUserRole.student,
  );
  final archivedCourse = creatorCourse.copyWith(isArchived: true);

  final liveSession = CourseLiveSession(
    id: 's1',
    courseId: 'c1',
    title: 'Week 5 Lecture',
    description: 'Raft Consensus',
    roomName: 'Greyboard-c1-1',
    status: LiveSessionStatus.live,
    isStrictProtected: true,
    enableWatermark: true,
    allowStudentRecording: false,
    violationCount: 2,
    createdOnUtc: DateTime.utc(2026, 12, 17, 10),
  );

  setUp(() {
    repository = _MockLiveSessionsRepo();
    updates = StreamController<CourseLiveSessionsCacheUpdate>.broadcast();
    removed = StreamController<String>.broadcast();
    when(() => repository.getCachedLiveSessionsSync('c1')).thenReturn(
      CourseLiveSessionsCacheSnapshot(
        sessions: [liveSession],
        isHydrated: true,
      ),
    );
    when(() => repository.liveSessionsUpdates)
        .thenAnswer((_) => updates.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removed.stream);
    when(() => repository.getLiveSessions('c1', forceRefresh: false))
        .thenAnswer((_) async => Right([liveSession]));
  });

  tearDown(() async {
    await updates.close();
    await removed.close();
  });

  Widget wrap(
    CourseDetail course,
    CourseLiveSessionsBloc bloc, {
    void Function(CourseDetail, CourseLiveSession)? onOpenRoom,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: CustomScrollView(
          slivers: [
            LiveSessionsTabSliver(
              course: course,
              bloc: bloc,
              onOpenRoomOverride: onOpenRoom,
            ),
          ],
        ),
      ),
    );
  }

  testWidgets(
    'Instructor sees Join Room, End, Alerts (2), Delete, and opens Violations sheet',
    (tester) async {
      when(() => repository.getViolations('c1', 's1', forceRefresh: false))
          .thenAnswer(
            (_) async => Right([
              LiveSessionViolation(
                id: 'v1',
                liveSessionId: 's1',
                userId: 'u1',
                userFullName: 'Omar Ali',
                studentIdInCourse: '2022100',
                violationType: LiveSessionViolationType.screenCaptureAttempt,
                details: 'Screen capture detected',
                clientPlatform: 'FlutteriOS',
                occurredAtUtc: DateTime.utc(2026, 12, 17, 11),
              ),
            ]),
          );

      final bloc = CourseLiveSessionsBloc(
        courseId: 'c1',
        repository: repository,
        getLiveSessionsUseCase: GetCourseLiveSessionsUseCase(repository),
        createLiveSessionUseCase: CreateLiveSessionUseCase(repository),
        startLiveSessionUseCase: StartLiveSessionUseCase(repository),
        endLiveSessionUseCase: EndLiveSessionUseCase(repository),
        deleteLiveSessionUseCase: DeleteLiveSessionUseCase(repository),
        getViolationsUseCase: GetLiveSessionViolationsUseCase(repository),
      )..add(const CourseLiveSessionsLoadRequested());
      addTearDown(bloc.close);

      await tester.pumpWidget(wrap(creatorCourse, bloc));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const Key('live_session_join_s1')), findsOneWidget);
      expect(find.byKey(const Key('live_session_end_s1')), findsOneWidget);
      expect(find.byKey(const Key('live_session_alerts_s1')), findsOneWidget);
      expect(find.byKey(const Key('live_session_delete_s1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('live_session_alerts_s1')));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('live_violation_row_v1')), findsOneWidget);
      expect(find.text('Omar Ali'), findsOneWidget);
    },
  );

  testWidgets(
    'Student sees Join Session without End/Delete/Alerts, and archived hides Join',
    (tester) async {
      final bloc = CourseLiveSessionsBloc(
        courseId: 'c1',
        repository: repository,
        getLiveSessionsUseCase: GetCourseLiveSessionsUseCase(repository),
        createLiveSessionUseCase: CreateLiveSessionUseCase(repository),
        startLiveSessionUseCase: StartLiveSessionUseCase(repository),
        endLiveSessionUseCase: EndLiveSessionUseCase(repository),
        deleteLiveSessionUseCase: DeleteLiveSessionUseCase(repository),
        getViolationsUseCase: GetLiveSessionViolationsUseCase(repository),
      )..add(const CourseLiveSessionsLoadRequested());
      addTearDown(bloc.close);

      CourseLiveSession? opened;
      await tester.pumpWidget(
        wrap(studentCourse, bloc, onOpenRoom: (_, s) => opened = s),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const Key('live_session_join_s1')), findsOneWidget);
      expect(find.byKey(const Key('live_session_end_s1')), findsNothing);
      expect(find.byKey(const Key('live_session_alerts_s1')), findsNothing);
      expect(find.byKey(const Key('live_session_delete_s1')), findsNothing);

      await tester.tap(find.byKey(const Key('live_session_join_s1')));
      expect(opened?.id, 's1');

      await tester.pumpWidget(wrap(archivedCourse, bloc));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('live_session_join_s1')), findsNothing);
      expect(find.byKey(const Key('live_session_end_s1')), findsNothing);
      expect(find.byKey(const Key('live_session_delete_s1')), findsNothing);
      expect(find.byKey(const Key('live_session_alerts_s1')), findsOneWidget);
    },
  );
}
