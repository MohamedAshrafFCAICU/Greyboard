import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/course_live_sessions_usecases.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_live_sessions_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_live_sessions_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_live_sessions_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockLiveSessionsRepo extends Mock
    implements ICourseLiveSessionsRepository {}

void main() {
  late _MockLiveSessionsRepo repository;
  late StreamController<CourseLiveSessionsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final liveSession = CourseLiveSession(
    id: 's1',
    courseId: 'c1',
    title: 'Week 5 Live',
    roomName: 'Greyboard-c1-1',
    status: LiveSessionStatus.live,
    isStrictProtected: true,
    enableWatermark: true,
    allowStudentRecording: false,
    violationCount: 1,
    createdOnUtc: DateTime.utc(2026, 12, 17, 10),
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateLiveSessionInput(courseId: 'c1', title: 'Fallback'),
    );
  });

  setUp(() {
    repository = _MockLiveSessionsRepo();
    updatesController =
        StreamController<CourseLiveSessionsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.getCachedLiveSessionsSync('c1')).thenReturn(null);
    when(() => repository.liveSessionsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  CourseLiveSessionsBloc buildBloc() => CourseLiveSessionsBloc(
    courseId: 'c1',
    repository: repository,
    getLiveSessionsUseCase: GetCourseLiveSessionsUseCase(repository),
    createLiveSessionUseCase: CreateLiveSessionUseCase(repository),
    startLiveSessionUseCase: StartLiveSessionUseCase(repository),
    endLiveSessionUseCase: EndLiveSessionUseCase(repository),
    deleteLiveSessionUseCase: DeleteLiveSessionUseCase(repository),
    getViolationsUseCase: GetLiveSessionViolationsUseCase(repository),
  );

  blocTest<CourseLiveSessionsBloc, CourseLiveSessionsState>(
    'loads live sessions cleanly and sets hasActiveLiveSession',
    build: () {
      when(() => repository.getLiveSessions('c1', forceRefresh: false))
          .thenAnswer((_) async => Right([liveSession]));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const CourseLiveSessionsLoadRequested()),
    expect: () => [
      const CourseLiveSessionsState(
        courseId: 'c1',
        status: CourseLiveSessionsStatus.loading,
      ),
      CourseLiveSessionsState(
        courseId: 'c1',
        status: CourseLiveSessionsStatus.loaded,
        sessions: [liveSession],
      ),
    ],
    verify: (bloc) => expect(bloc.state.hasActiveLiveSession, isTrue),
  );

  blocTest<CourseLiveSessionsBloc, CourseLiveSessionsState>(
    'creates, ends, and deletes a session with optimistic busy lock cleared',
    build: () {
      final created = liveSession.copyWith(
        id: 's2',
        status: LiveSessionStatus.scheduled,
      );
      final ended = created.copyWith(status: LiveSessionStatus.ended);
      when(() => repository.createLiveSession(any()))
          .thenAnswer((_) async => Right(created));
      when(() => repository.endLiveSession('c1', 's2'))
          .thenAnswer((_) async => Right(ended));
      when(() => repository.deleteLiveSession('c1', 's2'))
          .thenAnswer((_) async => const Right(unit));
      return buildBloc();
    },
    act: (bloc) async {
      bloc.add(
        const CourseLiveSessionCreateSubmitted(
          CreateLiveSessionInput(
            courseId: 'c1',
            title: 'New Lecture',
            startImmediately: false,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CourseLiveSessionEndRequested('s2'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CourseLiveSessionDeleteRequested('s2'));
    },
    verify: (bloc) {
      expect(bloc.state.sessions, isEmpty);
      expect(bloc.state.busySessionIds, isEmpty);
      expect(
        bloc.state.actionMessage,
        CourseLiveSessionsBloc.deletedMessageKey,
      );
    },
  );

  blocTest<CourseLiveSessionsBloc, CourseLiveSessionsState>(
    'emits accessRevoked when load fails with CourseAccessRevokedFailure',
    build: () {
      when(() => repository.getLiveSessions('c1', forceRefresh: true))
          .thenAnswer(
            (_) async => const Left(CourseAccessRevokedFailure('Revoked')),
          );
      return buildBloc();
    },
    act: (bloc) =>
        bloc.add(const CourseLiveSessionsLoadRequested(forceRefresh: true)),
    verify: (bloc) => expect(bloc.state.accessRevoked, isTrue),
  );
}
