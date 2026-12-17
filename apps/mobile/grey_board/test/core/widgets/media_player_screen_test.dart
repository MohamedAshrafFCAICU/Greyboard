import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/services/app_lifecycle_notifier.dart';
import 'package:grey_board/core/services/secure_attachment_service.dart';
import 'package:grey_board/core/services/secure_media_preview_service.dart';
import 'package:grey_board/core/services/window_security_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:grey_board/core/widgets/media_player_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:video_player/video_player.dart';

class _MockMediaPreviewService extends Mock
    implements SecureMediaPreviewService {}

class _MockSecureAttachmentService extends Mock
    implements SecureAttachmentService {}

class _MockWindowSecurityService extends Mock
    implements WindowSecurityService {}

class _FakeVideoPlayerController extends ValueNotifier<VideoPlayerValue>
    with Fake
    implements VideoPlayerController {
  final List<double> speedCalls = [];
  final List<double> volumeCalls = [];
  final List<Duration> seekCalls = [];
  final Size initialSize;
  final bool failOnInitialize;

  _FakeVideoPlayerController({
    this.initialSize = const Size(1280, 720),
    this.failOnInitialize = false,
  }) : super(const VideoPlayerValue.uninitialized());

  @override
  Future<void> initialize() async {
    if (failOnInitialize) {
      throw StateError('Stream init failed');
    }
    value = VideoPlayerValue(
      duration: const Duration(minutes: 5),
      size: initialSize,
      isInitialized: true,
    );
  }

  @override
  Future<void> play() async {
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    seekCalls.add(position);
    value = value.copyWith(position: position);
  }

  @override
  Future<void> setVolume(double volume) async {
    volumeCalls.add(volume);
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    speedCalls.add(speed);
    value = value.copyWith(playbackSpeed: speed);
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }
}

void main() {
  late Directory tempDir;
  late File sampleFile;
  late _MockMediaPreviewService mediaService;
  late _MockWindowSecurityService windowSecurity;
  late AppLifecycleNotifier lifecycleNotifier;

  setUpAll(() {
    registerFallbackValue(MediaPreviewScope.content);
    registerFallbackValue(Duration.zero);
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gb_player_ui_');
    sampleFile = File('${tempDir.path}/sample.mp4')..writeAsBytesSync([0, 1]);
    mediaService = _MockMediaPreviewService();
    windowSecurity = _MockWindowSecurityService();
    lifecycleNotifier = AppLifecycleNotifier();

    when(() => windowSecurity.acquireSecureScreen(any()))
        .thenAnswer((_) async {});
    when(() => windowSecurity.releaseSecureScreen(any()))
        .thenAnswer((_) async {});
    when(
      () => mediaService.getSavedPositionMsSync(
        courseId: any(named: 'courseId'),
        scope: any(named: 'scope'),
        itemId: any(named: 'itemId'),
      ),
    ).thenReturn(null);
    when(
      () => mediaService.savePlaybackPosition(
        courseId: any(named: 'courseId'),
        scope: any(named: 'scope'),
        itemId: any(named: 'itemId'),
        position: any(named: 'position'),
        duration: any(named: 'duration'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() async {
    lifecycleNotifier.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget buildPlayer(
    MediaPlayerArgs args, {
    required _FakeVideoPlayerController controller,
    MediaStreamControllerFactory? streamControllerFactoryOverride,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.getThemeData(
        AppThemeMode.light,
        languageCode: locale.languageCode,
      ),
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: MediaPlayerScreen(
        args: args,
        mediaService: mediaService,
        windowSecurityService: windowSecurity,
        lifecycleNotifier: lifecycleNotifier,
        controllerFactoryOverride: (_) => controller,
        streamControllerFactoryOverride: streamControllerFactoryOverride,
        videoViewBuilderOverride: (_) =>
            const SizedBox.expand(key: Key('fake_video_texture')),
      ),
    );
  }

  testWidgets(
    'Video player renders controls, restores saved position, toggles speed/mute/fullscreen, and skips FLAG_SECURE when preventRecording is false',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeController = _FakeVideoPlayerController();
      when(
        () => mediaService.getSavedPositionMsSync(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat1',
        ),
      ).thenReturn(30000);

      when(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat1',
          endpointPath: any(named: 'endpointPath'),
          fileName: 'lecture.mp4',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async =>
            LoadedMediaFile(file: sampleFile, kind: DownloadedMediaKind.video),
      );

      const args = MediaPlayerArgs(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat1',
        endpointPath: '/download',
        fileName: 'lecture.mp4',
        fileSizeBytes: 1024,
        isVideo: true,
        preventRecording: false,
      );

      await tester.pumpWidget(buildPlayer(args, controller: fakeController));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fake_video_texture')), findsOneWidget);
      expect(find.byKey(const Key('video_play_pause_button')), findsOneWidget);
      expect(find.byKey(const Key('media_timestamp_label')), findsOneWidget);
      expect(fakeController.seekCalls, contains(const Duration(seconds: 30)));
      verifyNever(() => windowSecurity.acquireSecureScreen(any()));

      // Mute toggle
      await tester.tap(find.byKey(const Key('video_mute_button')));
      await tester.pump();
      expect(fakeController.volumeCalls, contains(0.0));

      // Speed menu -> 1.5x
      await tester.tap(find.byKey(const Key('media_speed_menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('media_speed_1.5x')));
      await tester.pumpAndSettle();
      expect(fakeController.speedCalls, contains(1.5));

      // Fullscreen toggle + System Back exits fullscreen instead of popping route
      await tester.tap(find.byKey(const Key('video_fullscreen_button')));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);

      final popScope = tester.widget<PopScope>(
        find.byKey(const Key('media_player_pop_scope')),
      );
      expect(popScope.canPop, isFalse);
      popScope.onPopInvokedWithResult?.call(false, null);
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);

      // Pause on app backgrounding
      lifecycleNotifier.handleLifecycleState(AppLifecycleState.paused);
      await tester.pump();
      expect(fakeController.value.isPlaying, isFalse);

      // Advance past 3s auto-hide timer before teardown
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'Protected video acquires FLAG_SECURE when preventRecording is true and releases on dispose',
    (tester) async {
      final fakeController = _FakeVideoPlayerController(initialSize: Size.zero);
      when(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_sec',
          endpointPath: any(named: 'endpointPath'),
          fileName: 'protected.mp4',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async =>
            LoadedMediaFile(file: sampleFile, kind: DownloadedMediaKind.video),
      );

      const args = MediaPlayerArgs(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat_sec',
        endpointPath: '/download',
        fileName: 'protected.mp4',
        fileSizeBytes: 1024,
        isVideo: true,
        preventRecording: true,
      );

      await tester.pumpWidget(buildPlayer(args, controller: fakeController));
      await tester.pumpAndSettle();

      expect(find.text('Recording protected'), findsOneWidget);
      final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio));
      expect(aspect.aspectRatio, closeTo(16 / 9, 0.01));
      verify(() => windowSecurity.acquireSecureScreen(any())).called(1);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump();
      verify(() => windowSecurity.releaseSecureScreen(any())).called(1);
    },
  );

  testWidgets(
    'Audio player renders AudioPlayerCard without VideoPlayer widget in EN & AR 1.2x',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.announcements,
          itemId: 'att_audio',
          endpointPath: any(named: 'endpointPath'),
          fileName: 'summary.mp3',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async =>
            LoadedMediaFile(file: sampleFile, kind: DownloadedMediaKind.audio),
      );

      const args = MediaPlayerArgs(
        courseId: 'c1',
        scope: MediaPreviewScope.announcements,
        itemId: 'att_audio',
        endpointPath: '/download',
        fileName: 'summary.mp3',
        fileSizeBytes: 512,
        isVideo: false,
      );

      for (final locale in [const Locale('en'), const Locale('ar')]) {
        final fakeController = _FakeVideoPlayerController();
        await tester.pumpWidget(
          buildPlayer(
            args,
            controller: fakeController,
            locale: locale,
            textScale: 1.2,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('audio_player_card')), findsOneWidget);
        expect(find.byType(VideoPlayer), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('403 revocation exits gracefully with error feedback', (
    tester,
  ) async {
    final fakeController = _FakeVideoPlayerController();
    when(
      () => mediaService.loadMediaFile(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat_rev',
        endpointPath: any(named: 'endpointPath'),
        fileName: 'revoked.mp4',
        onProgress: any(named: 'onProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenThrow(const CourseAccessRevokedException('Revoked', 403));

    await tester.pumpWidget(
      buildPlayer(
        const MediaPlayerArgs(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_rev',
          endpointPath: '/download',
          fileName: 'revoked.mp4',
          fileSizeBytes: 512,
          isVideo: true,
        ),
        controller: fakeController,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to play media'), findsOneWidget);
  });

  testWidgets(
    'Large > 25 MB online video uses authenticated stream target and falls back to loadMediaFile on stream init failure',
    (tester) async {
      const largeSize = 30 * 1024 * 1024;
      const args = MediaPlayerArgs(
        courseId: 'c1',
        scope: MediaPreviewScope.content,
        itemId: 'mat_stream',
        endpointPath: '/api/course/c1/content/mat_stream/download',
        fileName: 'lecture_big.mp4',
        fileSizeBytes: largeSize,
        isVideo: true,
      );

      when(
        () => mediaService.prepareOnlineVideoStream(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_stream',
          endpointPath: '/api/course/c1/content/mat_stream/download',
          fileName: 'lecture_big.mp4',
          fileSizeBytes: largeSize,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => MediaStreamTarget(
          uri: Uri.parse(
            'https://api.greyboard.test/api/course/c1/content/mat_stream/download',
          ),
          headers: const {'Authorization': 'Bearer jwt123'},
        ),
      );

      final streamController = _FakeVideoPlayerController();
      final unusedFileController = _FakeVideoPlayerController();
      Uri? capturedUri;
      Map<String, String>? capturedHeaders;

      await tester.pumpWidget(
        buildPlayer(
          args,
          controller: unusedFileController,
          streamControllerFactoryOverride: (uri, headers) {
            capturedUri = uri;
            capturedHeaders = headers;
            return streamController;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        capturedUri?.toString(),
        'https://api.greyboard.test/api/course/c1/content/mat_stream/download',
      );
      expect(capturedHeaders?['Authorization'], 'Bearer jwt123');
      verifyNever(
        () => mediaService.loadMediaFile(
          courseId: any(named: 'courseId'),
          scope: any(named: 'scope'),
          itemId: any(named: 'itemId'),
          endpointPath: any(named: 'endpointPath'),
          fileName: any(named: 'fileName'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );

      // Advance past 3s auto-hide timer and unmount cleanly before fallback scenario
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump();

      // Fallback when stream controller initialize() fails
      final failingStreamController = _FakeVideoPlayerController(
        failOnInitialize: true,
      );
      final fallbackFileController = _FakeVideoPlayerController();
      when(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_stream',
          endpointPath: '/api/course/c1/content/mat_stream/download',
          fileName: 'lecture_big.mp4',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async =>
            LoadedMediaFile(file: sampleFile, kind: DownloadedMediaKind.video),
      );

      await tester.pumpWidget(
        buildPlayer(
          const MediaPlayerArgs(
            courseId: 'c1',
            scope: MediaPreviewScope.content,
            itemId: 'mat_stream',
            endpointPath: '/api/course/c1/content/mat_stream/download',
            fileName: 'lecture_big.mp4',
            fileSizeBytes: largeSize,
            isVideo: true,
          ),
          controller: fallbackFileController,
          streamControllerFactoryOverride: (_, _) => failingStreamController,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fake_video_texture')), findsOneWidget);
      verify(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_stream',
          endpointPath: '/api/course/c1/content/mat_stream/download',
          fileName: 'lecture_big.mp4',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'Save to Device action renders only when allowDeviceDownload is true and calls downloadEndpointPath',
    (tester) async {
      final controller = _FakeVideoPlayerController();
      when(
        () => mediaService.loadMediaFile(
          courseId: 'c1',
          scope: MediaPreviewScope.content,
          itemId: 'mat_dl',
          endpointPath: '/dl?mode=view',
          fileName: 'slides.mp3',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async =>
            LoadedMediaFile(file: sampleFile, kind: DownloadedMediaKind.audio),
      );

      // Hidden when allowDeviceDownload == false
      await tester.pumpWidget(
        buildPlayer(
          const MediaPlayerArgs(
            courseId: 'c1',
            scope: MediaPreviewScope.content,
            itemId: 'mat_dl',
            endpointPath: '/dl?mode=view',
            downloadEndpointPath: '/dl?mode=download',
            fileName: 'slides.mp3',
            fileSizeBytes: 1024,
            isVideo: false,
            allowDeviceDownload: false,
          ),
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media_player_save_button')), findsNothing);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump();

      // Shown when allowDeviceDownload == true
      final attachmentService = _MockSecureAttachmentService();
      when(
        () => attachmentService.downloadBytesForDeviceExport(
          courseId: 'c1',
          endpointPath: '/dl?mode=download',
        ),
      ).thenAnswer((_) async => Uint8List.fromList([1, 2, 3, 4]));
      String? savedName;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaPlayerScreen(
            args: const MediaPlayerArgs(
              courseId: 'c1',
              scope: MediaPreviewScope.content,
              itemId: 'mat_dl',
              endpointPath: '/dl?mode=view',
              downloadEndpointPath: '/dl?mode=download',
              fileName: 'slides.mp3',
              fileSizeBytes: 1024,
              isVideo: false,
              allowDeviceDownload: true,
            ),
            mediaService: mediaService,
            attachmentService: attachmentService,
            windowSecurityService: windowSecurity,
            lifecycleNotifier: lifecycleNotifier,
            controllerFactoryOverride: (_) => _FakeVideoPlayerController(),
            saveFileOverride: ({dialogTitle, fileName, bytes}) async {
              savedName = fileName;
              return '/saved/$fileName';
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media_player_save_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('media_player_save_button')));
      await tester.pumpAndSettle();
      expect(savedName, 'slides.mp3');
      verify(
        () => attachmentService.downloadBytesForDeviceExport(
          courseId: 'c1',
          endpointPath: '/dl?mode=download',
        ),
      ).called(1);
    },
  );
}
