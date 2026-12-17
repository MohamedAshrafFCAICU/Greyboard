import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/services/live_media_permissions_service.dart';
import 'package:grey_board/core/services/window_security_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_status_badge.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/course_live_sessions_usecases.dart';
import 'package:grey_board/features/courses/presentation/bloc/live_session_room_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/live_session_room_screen.dart';
import 'package:grey_board/features/courses/presentation/utils/jitsi_room_controller.dart';
import 'package:grey_board/features/courses/presentation/widgets/floating_student_watermark.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockLiveSessionsRepo extends Mock
    implements ICourseLiveSessionsRepository {}

class _FakeRoomController implements IJitsiRoomController {
  int toggleFilmStripCalls = 0;
  int toggleTileViewCalls = 0;

  @override
  Widget buildView(BuildContext context) =>
      const ColoredBox(color: Colors.black, key: Key('fake_room_webview'));

  @override
  Future<void> dispose() async {}

  @override
  Future<void> loadRoom(
    JoinLiveSessionInfo info, {
    required VoidCallback onReadyToClose,
    required ValueChanged<String> onError,
  }) async {}

  @override
  Future<void> toggleFilmStrip() async {
    toggleFilmStripCalls++;
  }

  @override
  Future<void> toggleTileView() async {
    toggleTileViewCalls++;
  }
}

void main() {
  late _MockLiveSessionsRepo repository;
  late StreamController<bool> captureStream;

  const studentJoin = JoinLiveSessionInfo(
    sessionId: 's1',
    title: 'Week 5 Classroom',
    jitsiDomain: 'meet.jit.si',
    roomName: 'Greyboard-c1-123',
    isModerator: false,
    displayName: 'Sara Ahmed',
    email: 'sara@fcai.edu',
    studentIdInCourse: '2022001',
    isStrictProtected: true,
    enableWatermark: true,
    allowStudentRecording: false,
    watermarkText: 'Sara Ahmed • ID: 2022001 • sara@fcai.edu',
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
    when(() => repository.joinLiveSession('c1', 's1'))
        .thenAnswer((_) async => const Right(studentJoin));
    when(() => repository.reportViolation(any()))
        .thenAnswer((_) async => const Right(unit));
  });

  tearDown(() async {
    await captureStream.close();
  });

  testWidgets(
    'renders dark edge-to-edge room, monochrome top bar controls, subtle watermark, and confirm dialog on back',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeRoomController = _FakeRoomController();
      final bloc = LiveSessionRoomBloc(
        courseId: 'c1',
        sessionId: 's1',
        joinLiveSessionUseCase: JoinLiveSessionUseCase(repository),
        reportViolationUseCase: ReportLiveSessionViolationUseCase(repository),
        permissionsService: LiveMediaPermissionsService(
          requestOverride: () async => true,
        ),
        windowSecurityService: WindowSecurityService(
          isAndroidPlatform: () => false,
          isIosPlatform: () => false,
          captureEventsOverride: captureStream.stream,
        ),
        roomController: fakeRoomController,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LiveSessionRoomScreen(
            courseId: 'c1',
            sessionId: 's1',
            bloc: bloc,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const Key('live_session_dark_canvas')), findsOneWidget);
      expect(find.byKey(const Key('fake_room_webview')), findsOneWidget);
      expect(find.byType(AppStatusBadge), findsNothing);
      expect(
        find.byKey(const Key('live_session_protection_indicator')),
        findsOneWidget,
      );

      expect(find.byType(FloatingStudentWatermark), findsOneWidget);
      final watermarkFinder = find.byKey(
        const Key('live_session_floating_watermark'),
      );
      expect(watermarkFinder, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FloatingStudentWatermark),
          matching: find.byType(DecoratedBox),
        ),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const Key('live_session_toggle_strip_button')),
      );
      await tester.tap(
        find.byKey(const Key('live_session_toggle_tileview_button')),
      );
      await tester.pump();
      expect(fakeRoomController.toggleFilmStripCalls, 1);
      expect(fakeRoomController.toggleTileViewCalls, 1);

      await tester.tap(find.byIcon(AppIcons.arrowBack));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Leave Live Session?'), findsOneWidget);
    },
  );

  test('WebViewJitsiRoomController.buildJitsiHtml configures JVB codecs, header suppression, pre-create iframe allow, and strips desktop button', () {
    final html = WebViewJitsiRoomController.buildJitsiHtml(studentJoin);

    expect(
      html,
      contains(
        '"videoQuality":{"codecPreferenceOrder":["VP8","H264"],"disabledCodec":"AV1"}',
      ),
    );
    expect(html, contains('"p2p":{"enabled":false}'));
    expect(html, contains('"subject":"Week 5 Classroom"'));
    expect(
      html,
      contains('"conferenceInfo":{"alwaysVisible":[],"autoHide":[]}'),
    );
    expect(html, contains('"hideConferenceSubject":true'));
    expect(html, contains('"startAudioOnly":false'));
    expect(html, contains('"disableThirdPartyRequests":true'));
    expect(html, contains('"filmstrip"'));
    expect(html, contains('"tileview"'));
    expect(html, isNot(contains('"desktop"')));
    expect(html, contains('window._jitsiApi = api'));
    expect(html, contains('MutationObserver'));
    expect(
      html,
      contains(
        "node.allow = 'camera; microphone; fullscreen; display-capture; autoplay; clipboard-write';",
      ),
    );
    expect(html, isNot(contains('playsinline')));
  });
}
