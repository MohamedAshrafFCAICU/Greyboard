import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';
import 'app_content_card.dart';
import 'app_header_badge.dart';
import 'app_status_badge.dart';
import 'media_player_controls.dart';

/// Shared playback callbacks and display flags consumed by video/audio surfaces.
class MediaPlaybackControls {
  final bool isScrubbing;
  final double scrubPositionMs;
  final bool isMuted;
  final double playbackSpeed;
  final bool preventRecording;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onReplay10;
  final VoidCallback onForward10;
  final ValueChanged<double> onScrubStart;
  final ValueChanged<double> onScrubChange;
  final ValueChanged<double> onScrubEnd;
  final ValueChanged<double> onSelectSpeed;
  final VoidCallback onToggleMute;

  const MediaPlaybackControls({
    required this.isScrubbing,
    required this.scrubPositionMs,
    required this.isMuted,
    required this.playbackSpeed,
    required this.preventRecording,
    required this.onTogglePlayPause,
    required this.onReplay10,
    required this.onForward10,
    required this.onScrubStart,
    required this.onScrubChange,
    required this.onScrubEnd,
    required this.onSelectSpeed,
    required this.onToggleMute,
  });
}

/// Monochrome video player surface with auto-hiding overlay controls and
/// `16/9` aspect-ratio fallback when dimensions are absent.
class VideoPlayerSurface extends StatelessWidget {
  final VideoPlayerController controller;
  final MediaPlaybackControls controls;
  final bool showControls;
  final bool isFullscreen;
  final VoidCallback onToggleOverlay;
  final VoidCallback onToggleFullscreen;
  final Widget Function(VideoPlayerController controller)?
  videoViewBuilderOverride;

  const VideoPlayerSurface({
    super.key,
    required this.controller,
    required this.controls,
    required this.showControls,
    required this.isFullscreen,
    required this.onToggleOverlay,
    required this.onToggleFullscreen,
    this.videoViewBuilderOverride,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final rawRatio = value.aspectRatio;
        final hasDimensions = value.size.width > 0 && value.size.height > 0;
        final safeRatio = (hasDimensions && rawRatio.isFinite && rawRatio > 0)
            ? rawRatio
            : (16 / 9);

        return ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: safeRatio,
                  child:
                      videoViewBuilderOverride?.call(controller) ??
                      VideoPlayer(controller),
                ),
              ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: onToggleOverlay,
                ),
              ),
              if (controls.preventRecording && showControls)
                PositionedDirectional(
                  top: AppSpacing.md,
                  start: AppSpacing.md,
                  child: SafeArea(
                    bottom: false,
                    child: AppStatusBadge(
                      label: l10n.mediaPlayerProtectedNotice,
                      icon: AppIcons.shield,
                      variant: AppStatusBadgeVariant.neutral,
                    ),
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !showControls,
                  child: AnimatedOpacity(
                    opacity: showControls ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: _buildOverlayChrome(l10n, value),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverlayChrome(AppLocalizations l10n, VideoPlayerValue value) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.45),
            Colors.black.withValues(alpha: 0.20),
            Colors.black.withValues(alpha: 0.72),
          ],
        ),
      ),
      child: SafeArea(
        top: isFullscreen,
        bottom: true,
        child: Column(
          children: [
            const Spacer(),
            _TransportRow(
              isPlaying: value.isPlaying,
              controls: controls,
              replayKey: const Key('video_replay_10_button'),
              playKey: const Key('video_play_pause_button'),
              forwardKey: const Key('video_forward_10_button'),
              iconColor: Colors.white,
              playBackground: Colors.white,
              playForeground: Colors.black,
              replaySize: 32,
              playSize: 32,
              buttonExtent: 56,
              gap: AppSpacing.lg,
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MediaPlayerSeekBar(
                    position: value.position,
                    duration: value.duration,
                    isScrubbing: controls.isScrubbing,
                    scrubPositionMs: controls.scrubPositionMs,
                    onScrubStart: controls.onScrubStart,
                    onScrubChange: controls.onScrubChange,
                    onScrubEnd: controls.onScrubEnd,
                    onDarkSurface: true,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      MediaPlayerSpeedMenu(
                        currentSpeed: controls.playbackSpeed,
                        onSelectSpeed: controls.onSelectSpeed,
                        onDarkSurface: true,
                      ),
                      const Spacer(),
                      IconButton(
                        key: const Key('video_mute_button'),
                        tooltip: controls.isMuted
                            ? l10n.mediaPlayerUnmuteTooltip
                            : l10n.mediaPlayerMuteTooltip,
                        color: Colors.white,
                        icon: Icon(
                          controls.isMuted
                              ? AppIcons.volumeOff
                              : AppIcons.volumeOn,
                        ),
                        onPressed: controls.onToggleMute,
                      ),
                      IconButton(
                        key: const Key('video_fullscreen_button'),
                        tooltip: isFullscreen
                            ? l10n.mediaPlayerExitFullscreenTooltip
                            : l10n.mediaPlayerFullscreenTooltip,
                        color: Colors.white,
                        icon: Icon(
                          isFullscreen
                              ? AppIcons.fullscreenExit
                              : AppIcons.fullscreenEnter,
                        ),
                        onPressed: onToggleFullscreen,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Monochrome audio player card driven via [ValueListenableBuilder] without
/// mounting a `VideoPlayer` texture widget.
class AudioPlayerCard extends StatelessWidget {
  final String fileName;
  final VideoPlayerController controller;
  final MediaPlaybackControls controls;

  const AudioPlayerCard({
    super.key,
    required this.fileName,
    required this.controller,
    required this.controls,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppLayout.subScreenBottomClearance(context),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AppContentCard(
                key: const Key('audio_player_card'),
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHeaderBadge(icon: AppIcons.fileAudio),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '\u2066$fileName\u2069',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (controls.preventRecording) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: AppStatusBadge(
                          label: l10n.mediaPlayerProtectedNotice,
                          icon: AppIcons.shield,
                          variant: AppStatusBadgeVariant.neutral,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    MediaPlayerSeekBar(
                      position: value.position,
                      duration: value.duration,
                      isScrubbing: controls.isScrubbing,
                      scrubPositionMs: controls.scrubPositionMs,
                      onScrubStart: controls.onScrubStart,
                      onScrubChange: controls.onScrubChange,
                      onScrubEnd: controls.onScrubEnd,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _TransportRow(
                      isPlaying: value.isPlaying,
                      controls: controls,
                      replayKey: const Key('audio_replay_10_button'),
                      playKey: const Key('audio_play_pause_button'),
                      forwardKey: const Key('audio_forward_10_button'),
                      iconColor: theme.colorScheme.onSurface,
                      playBackground: theme.colorScheme.primary,
                      playForeground: theme.colorScheme.onPrimary,
                      replaySize: 28,
                      playSize: 30,
                      buttonExtent: 54,
                      gap: AppSpacing.md,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        MediaPlayerSpeedMenu(
                          currentSpeed: controls.playbackSpeed,
                          onSelectSpeed: controls.onSelectSpeed,
                        ),
                        const Spacer(),
                        IconButton(
                          key: const Key('audio_mute_button'),
                          tooltip: controls.isMuted
                              ? l10n.mediaPlayerUnmuteTooltip
                              : l10n.mediaPlayerMuteTooltip,
                          icon: Icon(
                            controls.isMuted
                                ? AppIcons.volumeOff
                                : AppIcons.volumeOn,
                          ),
                          onPressed: controls.onToggleMute,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TransportRow extends StatelessWidget {
  final bool isPlaying;
  final MediaPlaybackControls controls;
  final Key replayKey;
  final Key playKey;
  final Key forwardKey;
  final Color iconColor;
  final Color playBackground;
  final Color playForeground;
  final double replaySize;
  final double playSize;
  final double buttonExtent;
  final double gap;

  const _TransportRow({
    required this.isPlaying,
    required this.controls,
    required this.replayKey,
    required this.playKey,
    required this.forwardKey,
    required this.iconColor,
    required this.playBackground,
    required this.playForeground,
    required this.replaySize,
    required this.playSize,
    required this.buttonExtent,
    required this.gap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            key: replayKey,
            tooltip: l10n.mediaPlayerReplay10Tooltip,
            iconSize: replaySize,
            color: iconColor,
            icon: const Icon(AppIcons.replay10),
            onPressed: controls.onReplay10,
          ),
          SizedBox(width: gap),
          IconButton.filled(
            key: playKey,
            tooltip: isPlaying
                ? l10n.mediaPlayerPauseTooltip
                : l10n.mediaPlayerPlayTooltip,
            style: IconButton.styleFrom(
              backgroundColor: playBackground,
              foregroundColor: playForeground,
              minimumSize: Size(buttonExtent, buttonExtent),
            ),
            iconSize: playSize,
            icon: Icon(isPlaying ? AppIcons.pause : AppIcons.play),
            onPressed: controls.onTogglePlayPause,
          ),
          SizedBox(width: gap),
          IconButton(
            key: forwardKey,
            tooltip: l10n.mediaPlayerForward10Tooltip,
            iconSize: replaySize,
            color: iconColor,
            icon: const Icon(AppIcons.forward10),
            onPressed: controls.onForward10,
          ),
        ],
      ),
    );
  }
}
