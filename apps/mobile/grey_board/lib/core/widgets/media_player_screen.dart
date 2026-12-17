import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../constants/media_limits.dart';
import '../di/injection_container.dart';
import '../errors/exceptions.dart';
import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../services/app_lifecycle_notifier.dart';
import '../services/secure_attachment_service.dart';
import '../services/secure_media_preview_service.dart';
import '../services/window_security_service.dart';
import '../shell/feature_sub_screen_shell.dart';
import '../theme/theme.dart';
import '../utils/media_error_l10n.dart';
import '../utils/media_file_validator.dart';
import '../utils/snackbar_utils.dart';
import 'empty_state_indicator.dart';
import 'media_player_controls.dart';
import 'media_player_surfaces.dart';

/// Route arguments passed to [MediaPlayerScreen].
class MediaPlayerArgs extends Equatable {
  final String courseId;
  final MediaPreviewScope scope;
  final String itemId;
  final String endpointPath;
  final String? downloadEndpointPath;
  final String fileName;
  final int fileSizeBytes;
  final bool isVideo;
  final bool preventRecording;
  final bool allowDeviceDownload;

  const MediaPlayerArgs({
    required this.courseId,
    required this.scope,
    required this.itemId,
    required this.endpointPath,
    this.downloadEndpointPath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.isVideo,
    this.preventRecording = false,
    this.allowDeviceDownload = false,
  });

  @override
  List<Object?> get props => [
    courseId,
    scope,
    itemId,
    endpointPath,
    downloadEndpointPath,
    fileName,
    fileSizeBytes,
    isVideo,
    preventRecording,
    allowDeviceDownload,
  ];
}

typedef MediaControllerFactory = VideoPlayerController Function(File file);
typedef MediaStreamControllerFactory = VideoPlayerController Function(
  Uri uri,
  Map<String, String> headers,
);
typedef MediaSaveFileCallback = Future<String?> Function({
  String? dialogTitle,
  String? fileName,
  Uint8List? bytes,
});

/// Protected monochrome in-app audio/video player using disk-streamed media
/// (`<= 500 MB`) and `preventRecording`-gated Android `FLAG_SECURE`.
class MediaPlayerScreen extends StatefulWidget {
  final MediaPlayerArgs args;
  final SecureMediaPreviewService? mediaService;
  final SecureAttachmentService? attachmentService;
  final WindowSecurityService? windowSecurityService;
  final AppLifecycleNotifier? lifecycleNotifier;
  final MediaControllerFactory? controllerFactoryOverride;
  final MediaStreamControllerFactory? streamControllerFactoryOverride;
  final MediaSaveFileCallback? saveFileOverride;
  final Widget Function(VideoPlayerController controller)?
  videoViewBuilderOverride;

  const MediaPlayerScreen({
    super.key,
    required this.args,
    this.mediaService,
    this.attachmentService,
    this.windowSecurityService,
    this.lifecycleNotifier,
    this.controllerFactoryOverride,
    this.streamControllerFactoryOverride,
    this.saveFileOverride,
    this.videoViewBuilderOverride,
  });

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  static const Duration _controlsAutoHideDelay = Duration(seconds: 3);
  static const Duration _saveThrottleInterval = Duration(seconds: 5);

  late final SecureMediaPreviewService _mediaService;
  late final SecureAttachmentService? _attachmentService;
  late final WindowSecurityService _windowSecurity;
  AppLifecycleNotifier? _lifecycleNotifier;
  late final String _securityToken;

  CancelToken? _cancelToken;
  VideoPlayerController? _controller;
  Timer? _overlayHideTimer;

  bool _isLoading = true;
  bool _isSavingToDevice = false;
  double? _progress;
  String? _serverErrorMessage;
  bool _hasLoadError = false;
  bool _accessRevoked = false;
  bool _resolvedIsVideo = false;
  bool _hasRestoredPosition = false;
  bool _showControls = true;
  bool _isScrubbing = false;
  double _scrubPositionMs = 0.0;
  bool _isMuted = false;
  double _playbackSpeed = 1.0;
  bool _isFullscreen = false;
  bool _disposed = false;
  DateTime? _lastSavedAt;

  @override
  void initState() {
    super.initState();
    _mediaService = widget.mediaService ?? sl<SecureMediaPreviewService>();
    _attachmentService =
        widget.attachmentService ??
        (sl.isRegistered<SecureAttachmentService>()
            ? sl<SecureAttachmentService>()
            : null);
    _windowSecurity =
        widget.windowSecurityService ?? sl<WindowSecurityService>();
    _lifecycleNotifier =
        widget.lifecycleNotifier ??
        (sl.isRegistered<AppLifecycleNotifier>()
            ? sl<AppLifecycleNotifier>()
            : null);
    _securityToken = 'media_player_${identityHashCode(this)}';
    _resolvedIsVideo = widget.args.isVideo;

    if (widget.args.preventRecording) {
      unawaited(_windowSecurity.acquireSecureScreen(_securityToken));
    }
    _lifecycleNotifier?.stateNotifier.addListener(_onLifecycleChanged);
    _loadAndInitialize();
  }

  void _onLifecycleChanged() {
    if (_lifecycleNotifier?.isBackgrounded == true &&
        _controller != null &&
        _controller!.value.isInitialized &&
        _controller!.value.isPlaying) {
      unawaited(_controller!.pause());
      _persistPosition();
    }
  }

  Future<void> _loadAndInitialize() async {
    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;
    setState(() {
      _isLoading = true;
      _serverErrorMessage = null;
      _hasLoadError = false;
      _progress = null;
      _accessRevoked = false;
      _hasRestoredPosition = false;
    });

    try {
      if (widget.args.isVideo &&
          widget.args.fileSizeBytes >
              MediaLimits.onlineVideoRangeStreamThresholdBytes) {
        MediaStreamTarget? streamTarget;
        try {
          streamTarget = await _mediaService.prepareOnlineVideoStream(
            courseId: widget.args.courseId,
            scope: widget.args.scope,
            itemId: widget.args.itemId,
            endpointPath: widget.args.endpointPath,
            fileName: widget.args.fileName,
            fileSizeBytes: widget.args.fileSizeBytes,
            cancelToken: token,
          );
        } on CourseAccessRevokedException {
          rethrow;
        } on DioException catch (e) {
          if (e.type == DioExceptionType.cancel || token.isCancelled) rethrow;
          streamTarget = null;
        } on ServerException {
          streamTarget = null;
        }

        if (!mounted || token.isCancelled || _disposed) return;

        if (streamTarget != null) {
          final streamController =
              widget.streamControllerFactoryOverride?.call(
                streamTarget.uri,
                streamTarget.headers,
              ) ??
              VideoPlayerController.networkUrl(
                streamTarget.uri,
                httpHeaders: streamTarget.headers,
              );
          try {
            await streamController.initialize();
            if (!mounted || token.isCancelled || _disposed) {
              await streamController.dispose();
              return;
            }
            await _finalizeControllerInitialization(
              streamController,
              token: token,
              isVideo: true,
            );
            return;
          } catch (_) {
            await streamController.dispose();
            if (!mounted || token.isCancelled || _disposed) return;
          }
        }
      }

      final loaded = await _mediaService.loadMediaFile(
        courseId: widget.args.courseId,
        scope: widget.args.scope,
        itemId: widget.args.itemId,
        endpointPath: widget.args.endpointPath,
        fileName: widget.args.fileName,
        cancelToken: token,
        onProgress: (received, total) {
          if (!mounted || token.isCancelled) return;
          final effectiveTotal = total > 0 ? total : widget.args.fileSizeBytes;
          if (effectiveTotal > 0) {
            setState(
              () => _progress = (received / effectiveTotal).clamp(0.0, 1.0),
            );
          }
        },
      );
      if (!mounted || token.isCancelled || _disposed) return;

      final controller =
          widget.controllerFactoryOverride?.call(loaded.file) ??
          VideoPlayerController.file(loaded.file);
      await controller.initialize();
      if (!mounted || token.isCancelled || _disposed) {
        await controller.dispose();
        return;
      }

      await _finalizeControllerInitialization(
        controller,
        token: token,
        isVideo: loaded.kind == DownloadedMediaKind.video,
      );
    } on CourseAccessRevokedException {
      if (!mounted || token.isCancelled || _disposed) return;
      setState(() {
        _isLoading = false;
        _accessRevoked = true;
        _hasLoadError = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        SnackBarUtils.showError(context, context.l10n.courseAccessRevokedToast);
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || !mounted || _disposed) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
      });
    } on ServerException catch (e) {
      if (!mounted || token.isCancelled || _disposed) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
        _serverErrorMessage =
            context.l10n.courseRestrictionErrorMessage(e.errorCode) ??
            e.message;
      });
    } catch (_) {
      if (!mounted || token.isCancelled || _disposed) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
      });
    }
  }

  Future<void> _finalizeControllerInitialization(
    VideoPlayerController controller, {
    required CancelToken token,
    required bool isVideo,
  }) async {
    final duration = controller.value.duration;
    final savedMs = _mediaService.getSavedPositionMsSync(
      courseId: widget.args.courseId,
      scope: widget.args.scope,
      itemId: widget.args.itemId,
    );
    if (savedMs != null &&
        savedMs > 0 &&
        (duration == Duration.zero ||
            savedMs < duration.inMilliseconds - 3000)) {
      await controller.seekTo(Duration(milliseconds: savedMs));
    }
    if (!mounted || token.isCancelled || _disposed) {
      await controller.dispose();
      return;
    }
    _hasRestoredPosition = true;
    controller.addListener(_onControllerTick);
    await controller.play();
    if (!mounted || _disposed) return;

    setState(() {
      _controller = controller;
      _resolvedIsVideo = isVideo;
      _isLoading = false;
      _progress = null;
      _showControls = true;
    });
    _scheduleOverlayAutoHide();
  }

  void _onControllerTick() {
    if (_disposed || !mounted || _controller == null) return;
    final val = _controller!.value;
    if (!val.isInitialized) return;
    if (val.isPlaying && _hasRestoredPosition) {
      final now = DateTime.now();
      if (_lastSavedAt == null ||
          now.difference(_lastSavedAt!) >= _saveThrottleInterval) {
        _lastSavedAt = now;
        _persistPosition();
      }
    } else if (!val.isPlaying && !_showControls && _resolvedIsVideo) {
      _overlayHideTimer?.cancel();
      setState(() => _showControls = true);
    }
  }

  void _persistPosition() {
    final c = _controller;
    if (!_hasRestoredPosition || c == null || !c.value.isInitialized) return;
    unawaited(
      _mediaService.savePlaybackPosition(
        courseId: widget.args.courseId,
        scope: widget.args.scope,
        itemId: widget.args.itemId,
        position: c.value.position,
        duration: c.value.duration,
      ),
    );
  }

  void _scheduleOverlayAutoHide() {
    _overlayHideTimer?.cancel();
    if (!_resolvedIsVideo ||
        _isScrubbing ||
        !(_controller?.value.isPlaying ?? false)) {
      return;
    }
    _overlayHideTimer = Timer(_controlsAutoHideDelay, () {
      if (!mounted || _disposed || _isScrubbing) return;
      if (_controller?.value.isPlaying ?? false) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleOverlay() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _scheduleOverlayAutoHide();
    } else {
      _overlayHideTimer?.cancel();
    }
  }

  Future<void> _togglePlayPause() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      await c.pause();
      _persistPosition();
      _overlayHideTimer?.cancel();
      if (mounted) setState(() => _showControls = true);
    } else {
      await c.play();
      if (mounted) setState(() => _showControls = true);
      _scheduleOverlayAutoHide();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final dur = c.value.duration;
    var target = c.value.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (dur > Duration.zero && target > dur) target = dur;
    await c.seekTo(target);
    _persistPosition();
    _scheduleOverlayAutoHide();
  }

  Future<void> _selectSpeed(double speed) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    await c.setPlaybackSpeed(speed);
    if (mounted) setState(() => _playbackSpeed = speed);
    _scheduleOverlayAutoHide();
  }

  Future<void> _toggleMute() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final nextMuted = !_isMuted;
    await c.setVolume(nextMuted ? 0.0 : 1.0);
    if (mounted) setState(() => _isMuted = nextMuted);
    _scheduleOverlayAutoHide();
  }

  Future<void> _toggleFullscreen() async {
    if (_isFullscreen) {
      await _exitFullscreen();
      return;
    }
    setState(() => _isFullscreen = true);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _scheduleOverlayAutoHide();
  }

  Future<void> _exitFullscreen() async {
    if (!_isFullscreen) return;
    if (mounted) setState(() => _isFullscreen = false);
    await SystemChrome.setPreferredOrientations(const []);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _disposed = true;
    _overlayHideTimer?.cancel();
    _cancelToken?.cancel();
    _lifecycleNotifier?.stateNotifier.removeListener(_onLifecycleChanged);
    _persistPosition();
    _controller?.removeListener(_onControllerTick);
    _controller?.dispose();
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    if (widget.args.preventRecording) {
      unawaited(_windowSecurity.releaseSecureScreen(_securityToken));
    }
    super.dispose();
  }

  Future<void> _handleSaveToDevice() async {
    final downloadPath = widget.args.downloadEndpointPath;
    final service = _attachmentService;
    if (_isSavingToDevice ||
        !widget.args.allowDeviceDownload ||
        downloadPath == null ||
        service == null) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _isSavingToDevice = true);
    try {
      final bytes = await service.downloadBytesForDeviceExport(
        courseId: widget.args.courseId,
        endpointPath: downloadPath,
      );
      if (!mounted || _disposed) return;
      final saver = widget.saveFileOverride ?? FilePicker.saveFile;
      final savedPath = await saver(
        dialogTitle: l10n.contentSaveToDeviceAction,
        fileName: widget.args.fileName,
        bytes: bytes,
      );
      if (savedPath != null && mounted && !_disposed) {
        SnackBarUtils.showSuccess(context, l10n.contentSavedToDeviceToast);
      }
    } on CourseAccessRevokedException {
      if (!mounted || _disposed) return;
      SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } on ServerException catch (e) {
      if (!mounted || _disposed) return;
      SnackBarUtils.showError(
        context,
        l10n.courseRestrictionErrorMessage(e.errorCode) ?? e.message,
      );
    } catch (_) {
      if (mounted && !_disposed) {
        SnackBarUtils.showError(context, l10n.contentSaveToDeviceFailedError);
      }
    } finally {
      if (mounted && !_disposed) setState(() => _isSavingToDevice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final icon = widget.args.isVideo ? AppIcons.fileVideo : AppIcons.fileAudio;
    final showSaveButton =
        !_isFullscreen &&
        widget.args.allowDeviceDownload &&
        widget.args.downloadEndpointPath != null &&
        _attachmentService != null &&
        !_isLoading &&
        !_hasLoadError &&
        !_accessRevoked &&
        _controller != null;
    return PopScope(
      key: const Key('media_player_pop_scope'),
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isFullscreen) unawaited(_exitFullscreen());
      },
      child: FeatureSubScreenShell(
        enableScroll: false,
        showAppBar: !_isFullscreen,
        title: '\u2066${widget.args.fileName}\u2069',
        titleIcon: icon,
        leadingActions: showSaveButton
            ? [
                IconButton(
                  key: const Key('media_player_save_button'),
                  tooltip: l10n.contentSaveToDeviceAction,
                  icon: const Icon(AppIcons.downloadFile, size: 22),
                  onPressed: _isSavingToDevice ? null : _handleSaveToDevice,
                ),
              ]
            : const [],
        body: _buildBody(context, l10n, icon),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    IconData icon,
  ) {
    if (_isLoading) {
      return MediaPlayerLoadingView(
        icon: icon,
        progress: _progress,
        onCancel: () {
          _cancelToken?.cancel();
          if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        },
      );
    }

    if (_accessRevoked || _hasLoadError || _controller == null) {
      return _buildErrorState(
        context,
        icon: AppIcons.statusError,
        title: l10n.mediaPlayerLoadFailedTitle,
        message: _accessRevoked
            ? l10n.courseAccessRevokedToast
            : (_serverErrorMessage ?? l10n.mediaPlayerLoadFailedBody),
        actionText: _accessRevoked ? null : l10n.retry,
        onAction: _accessRevoked ? null : _loadAndInitialize,
      );
    }

    final controller = _controller!;
    if (controller.value.hasError) {
      return _buildErrorState(
        context,
        icon: AppIcons.lock,
        title: l10n.mediaPlayerCodecUnsupportedTitle,
        message: l10n.mediaPlayerCodecUnsupportedBody(
          '\u2066${widget.args.fileName}\u2069',
        ),
        actionText: l10n.close,
        onAction: () {
          if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        },
      );
    }

    final controls = MediaPlaybackControls(
      isScrubbing: _isScrubbing,
      scrubPositionMs: _scrubPositionMs,
      isMuted: _isMuted,
      playbackSpeed: _playbackSpeed,
      preventRecording: widget.args.preventRecording,
      onTogglePlayPause: _togglePlayPause,
      onReplay10: () => _seekBy(const Duration(seconds: -10)),
      onForward10: () => _seekBy(const Duration(seconds: 10)),
      onScrubStart: (v) {
        _overlayHideTimer?.cancel();
        setState(() {
          _isScrubbing = true;
          _scrubPositionMs = v;
        });
      },
      onScrubChange: (v) => setState(() => _scrubPositionMs = v),
      onScrubEnd: (v) {
        setState(() => _isScrubbing = false);
        unawaited(
          controller
              .seekTo(Duration(milliseconds: v.round()))
              .then((_) => _persistPosition()),
        );
        _scheduleOverlayAutoHide();
      },
      onSelectSpeed: _selectSpeed,
      onToggleMute: _toggleMute,
    );

    if (_resolvedIsVideo) {
      return VideoPlayerSurface(
        controller: controller,
        controls: controls,
        showControls: _showControls,
        isFullscreen: _isFullscreen,
        onToggleOverlay: _toggleOverlay,
        onToggleFullscreen: _toggleFullscreen,
        videoViewBuilderOverride: widget.videoViewBuilderOverride,
      );
    }

    return AudioPlayerCard(
      fileName: widget.args.fileName,
      controller: controller,
      controls: controls,
    );
  }

  Widget _buildErrorState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String? actionText,
    required VoidCallback? onAction,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: AppLayout.subScreenBottomClearance(context),
      ),
      child: EmptyStateIndicator(
        icon: icon,
        title: title,
        message: message,
        actionText: actionText,
        onAction: onAction,
      ),
    );
  }
}
