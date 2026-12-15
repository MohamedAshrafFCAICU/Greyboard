import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';
import 'app_action_button.dart';
import 'app_loading_status_view.dart';
import 'app_popup_menu.dart';

/// Formats [duration] as `MM:SS` or `H:MM:SS` for LTR tabular display.
String formatMediaTimestamp(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

/// Loading view with progress percentage and cancel button for `MediaPlayerScreen`.
class MediaPlayerLoadingView extends StatelessWidget {
  final IconData icon;
  final double? progress;
  final VoidCallback onCancel;

  const MediaPlayerLoadingView({
    super.key,
    required this.icon,
    required this.progress,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppLoadingStatusView(
                message: l10n.mediaPlayerLoadingTitle,
                icon: icon,
              ),
              if (progress != null) ...[
                Text(
                  '\u2066${(progress! * 100).round()}%\u2069',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppActionButton(
                key: const Key('media_player_cancel_button'),
                label: l10n.cancel,
                variant: AppButtonVariant.outline,
                onPressed: onCancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Playback speed selector (`0.75x` .. `2x`) built on [AppPopupMenu].
class MediaPlayerSpeedMenu extends StatelessWidget {
  static const List<double> speeds = [0.75, 1.0, 1.25, 1.5, 2.0];

  final double currentSpeed;
  final ValueChanged<double> onSelectSpeed;
  final bool onDarkSurface;

  const MediaPlayerSpeedMenu({
    super.key,
    required this.currentSpeed,
    required this.onSelectSpeed,
    this.onDarkSurface = false,
  });

  String _formatSpeed(double speed) {
    final label = speed == speed.roundToDouble()
        ? speed.toInt().toString()
        : speed.toString();
    return '\u2066${label}x\u2069';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final fg = onDarkSurface ? Colors.white : theme.colorScheme.onSurface;
    final border = onDarkSurface
        ? Colors.white.withValues(alpha: 0.28)
        : theme.dividerColor;
    final bg = onDarkSurface
        ? Colors.white.withValues(alpha: 0.14)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65);

    return AppPopupMenu<double>(
      key: const Key('media_speed_menu'),
      tooltip: l10n.mediaPlayerSpeedTooltip,
      onSelected: onSelectSpeed,
      items: [
        for (final s in speeds)
          AppPopupMenuItem<double>(
            itemKey: Key('media_speed_${s}x'),
            value: s,
            label: _formatSpeed(s),
            icon: (currentSpeed - s).abs() < 0.01 ? AppIcons.check : null,
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(color: border),
        ),
        alignment: Alignment.center,
        child: Text(
          _formatSpeed(currentSpeed),
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: fg,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Scrub-safe LTR timeline slider with `\u2066elapsed / total\u2069` numerals.
class MediaPlayerSeekBar extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final bool isScrubbing;
  final double scrubPositionMs;
  final ValueChanged<double> onScrubStart;
  final ValueChanged<double> onScrubChange;
  final ValueChanged<double> onScrubEnd;
  final bool onDarkSurface;

  const MediaPlayerSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.isScrubbing,
    required this.scrubPositionMs,
    required this.onScrubStart,
    required this.onScrubChange,
    required this.onScrubEnd,
    this.onDarkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds.toDouble()
        : 1.0;
    final rawMs = isScrubbing
        ? scrubPositionMs
        : position.inMilliseconds.toDouble();
    final clampedMs = rawMs.clamp(0.0, totalMs).toDouble();
    final displayPos = Duration(milliseconds: clampedMs.round());

    final activeColor = onDarkSurface
        ? Colors.white
        : theme.colorScheme.primary;
    final inactiveColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.28)
        : theme.dividerColor;
    final labelColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.9)
        : theme.colorScheme.onSurfaceVariant;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
              activeTrackColor: activeColor,
              inactiveTrackColor: inactiveColor,
              thumbColor: activeColor,
              overlayColor: activeColor.withValues(alpha: 0.16),
            ),
            child: Slider(
              key: const Key('media_seek_slider'),
              value: clampedMs,
              min: 0.0,
              max: totalMs,
              onChangeStart: duration > Duration.zero ? onScrubStart : null,
              onChanged: duration > Duration.zero ? onScrubChange : null,
              onChangeEnd: duration > Duration.zero ? onScrubEnd : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '\u2066${formatMediaTimestamp(displayPos)} / '
                '${formatMediaTimestamp(duration)}\u2069',
                key: const Key('media_timestamp_label'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: labelColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
