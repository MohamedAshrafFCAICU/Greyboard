import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_loading_status_view.dart';
import '../bloc/live_session_room_state.dart';
import '../utils/jitsi_room_controller.dart';
import '../utils/live_session_ui_helper.dart';
import 'floating_student_watermark.dart';

class LiveSessionRoomStage extends StatelessWidget {
  final LiveSessionRoomState state;
  final IJitsiRoomController roomController;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  const LiveSessionRoomStage({
    super.key,
    required this.state,
    required this.roomController,
    required this.onRetry,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentTheme = Theme.of(context);
    final darkTheme = currentTheme.brightness == Brightness.dark
        ? currentTheme
        : buildOledTheme(
            languageCode: Localizations.localeOf(context).languageCode,
          );

    switch (state.status) {
      case LiveSessionRoomStatus.active:
        final info = state.joinInfo;
        return ColoredBox(
          color: const Color(0xFF09090B),
          child: Stack(
            fit: StackFit.expand,
            children: [
              roomController.buildView(context),
              if (info != null && info.enableWatermark && !info.isModerator)
                FloatingStudentWatermark(watermarkText: info.watermarkText),
            ],
          ),
        );

      case LiveSessionRoomStatus.initial:
      case LiveSessionRoomStatus.connecting:
        return Theme(
          data: darkTheme,
          child: ColoredBox(
            color: const Color(0xFF09090B),
            child: Center(
              child: AppLoadingStatusView(
                message: l10n.liveSessionConnectingMessage,
                icon: AppIcons.liveSessions,
              ),
            ),
          ),
        );

      case LiveSessionRoomStatus.permissionDenied:
        return Theme(
          data: darkTheme,
          child: ColoredBox(
            color: const Color(0xFF09090B),
            child: _CenteredRoomCard(
              icon: AppIcons.micOff,
              title: l10n.liveSessionPermissionsRequiredTitle,
              message: l10n.liveSessionPermissionsRequiredMessage,
              primaryLabel: l10n.retry,
              onPrimary: onRetry,
              secondaryLabel: l10n.liveSessionReturnAction,
              onSecondary: onExit,
            ),
          ),
        );

      case LiveSessionRoomStatus.blockedViolation:
        return Theme(
          data: darkTheme,
          child: ColoredBox(
            color: const Color(0xFF09090B),
            child: _CenteredRoomCard(
              key: const Key('live_session_violation_lockout_card'),
              icon: AppIcons.securityAlert,
              isDanger: true,
              title: l10n.liveSessionCaptureViolationTitle,
              message: l10n.liveSessionCaptureViolationMessage,
              primaryLabel: l10n.liveSessionRejoinAction,
              onPrimary: onRetry,
              secondaryLabel: l10n.liveSessionReturnAction,
              onSecondary: onExit,
            ),
          ),
        );

      case LiveSessionRoomStatus.error:
        return Theme(
          data: darkTheme,
          child: ColoredBox(
            color: const Color(0xFF09090B),
            child: _CenteredRoomCard(
              icon: AppIcons.statusError,
              isDanger: true,
              title: l10n.liveSessionJoinErrorTitle,
              message: LiveSessionUiHelper.resolveError(
                state.errorCode,
                state.errorMessage,
                l10n,
              ),
              primaryLabel: l10n.retry,
              onPrimary: onRetry,
              secondaryLabel: l10n.liveSessionReturnAction,
              onSecondary: onExit,
            ),
          ),
        );

      case LiveSessionRoomStatus.closed:
        return Theme(
          data: darkTheme,
          child: ColoredBox(
            color: const Color(0xFF09090B),
            child: _CenteredRoomCard(
              icon: AppIcons.videocamOff,
              title: l10n.liveSessionLeftTitle,
              message: l10n.liveSessionLeftMessage,
              primaryLabel: l10n.liveSessionReturnAction,
              onPrimary: onExit,
            ),
          ),
        );
    }
  }
}

class _CenteredRoomCard extends StatelessWidget {
  final IconData icon;
  final bool isDanger;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _CenteredRoomCard({
    super.key,
    required this.icon,
    this.isDanger = false,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            borderColor: isDanger
                ? theme.colorScheme.error.withValues(alpha: 0.4)
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                isDanger
                    ? AppHeaderBadge.solidCircle(
                        icon: icon,
                        backgroundColor: theme.colorScheme.error,
                      )
                    : AppHeaderBadge(icon: icon),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppActionButton(label: primaryLabel, onPressed: onPrimary),
                if (secondaryLabel != null && onSecondary != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppActionButton(
                    label: secondaryLabel!,
                    variant: AppButtonVariant.outline,
                    onPressed: onSecondary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
