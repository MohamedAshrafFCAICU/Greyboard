import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/live_media_permissions_service.dart';
import 'package:grey_board/core/services/window_security_service.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/course_live_sessions_usecases.dart';
import 'package:grey_board/features/courses/presentation/bloc/live_session_room_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/live_session_room_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/live_session_room_state.dart';
import 'package:grey_board/features/courses/presentation/utils/jitsi_room_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockLiveSessionsRepo extends Mock
    implements ICourseLiveSessionsRepository {}

class _FakeRoomController implements IJitsiRoomController {
  bool loaded = false;
  bool disposed = false;

  @override
  Widget buildView(BuildContext context) =>
      const SizedBox(key: Key('fake_jitsi_webview'));

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  Future<void> loadRoom(
    JoinLiveSessionInfo info, {
    required VoidCallback onReadyToClose,
    required ValueChanged<String> onError,
  }) async {
    loaded = true;
  }

  @override
  Future<void> toggleFilmStrip() async {}

  @override
  Future<void> toggleTileView() async {}
}

void main() {
  late _MockLiveSessionsRepo repository;
  late StreamController<bool> captureStream;
  late WindowSecurityService windowSecurityService;
  late _FakeRoomController roomController;

  const studentStrictJoin = JoinLiveSessionInfo(
    sessionId: 's1',
    title: 'Strict Lecture',
    jitsiDomain: '8x8.vc',
    roomName: 'app/room-1',
    jwt: 'jwt-1',
    isModerator: false,
    displayName: 'Sara',
    email: 'sara@fcai.edu',
    isStrictProtected: true,
    enableWatermark: true,
    allowStudentRecording: false,
    watermarkText: 'Sara • ID: 2022001 • sara@fcai.edu',
  );

  setUpAll(() {
    registerFallbackValue(
      const ReportLiveSessionViolationInput(
        courseId: 'c1',
        sessionId: 's1',
        violationType: LiveSessionViolationType.screenCaptureAttempt,
        details: 'capture',
      ),
    );
  });

  setUp(() {
    repository = _MockLiveSessionsRepo();
    captureStream = StreamController<bool>.broadcast();
    windowSecurityService = WindowSecurityService(
      isAndroidPlatform: () => false,
      isIosPlatform: () => false,
      captureEventsOverride: captureStream.stream,
    );
    roomController = _FakeRoomController();
    when(() => repository.reportViolation(any()))
        .thenAnswer((_) async => const Right(unit));
  });

  tearDown(() async {
    await captureStream.close();
  });

  LiveSessionRoomBloc buildBloc({required bool grantPermissions}) {
    return LiveSessionRoomBloc(
      courseId: 'c1',
      sessionId: 's1',
      joinLiveSessionUseCase: JoinLiveSessionUseCase(repository),
      reportViolationUseCase: ReportLiveSessionViolationUseCase(repository),
      permissionsService: LiveMediaPermissionsService(
        requestOverride: () async => grantPermissions,
      ),
      windowSecurityService: windowSecurityService,
      roomController: roomController,
    );
  }

  test(
    'emits permissionDenied when camera/mic permissions are denied',
    () async {
      final bloc = buildBloc(grantPermissions: false);
      addTearDown(bloc.close);

      bloc.add(const LiveSessionRoomStarted());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.status, LiveSessionRoomStatus.permissionDenied);
      verifyNever(() => repository.joinLiveSession(any(), any()));
    },
  );

  test('acquires WindowSecurityService on strict student join, handles iOS capture violation, and releases on close', () async {
    when(() => repository.joinLiveSession('c1', 's1'))
        .thenAnswer((_) async => const Right(studentStrictJoin));

    final bloc = buildBloc(grantPermissions: true);
    bloc.add(const LiveSessionRoomStarted());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.status, LiveSessionRoomStatus.active);
    expect(bloc.state.isSecureActive, isTrue);
    expect(windowSecurityService.isSecureActive, isTrue);
    expect(roomController.loaded, isTrue);

    captureStream.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.status, LiveSessionRoomStatus.blockedViolation);
    expect(roomController.disposed, isTrue);
    verify(() => repository.reportViolation(any())).called(1);

    await bloc.close();
    expect(windowSecurityService.isSecureActive, isFalse);
  });
}
