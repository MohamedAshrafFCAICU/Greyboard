import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_loading_status_view.dart';
import '../bloc/quiz_take_state.dart';
import '../utils/quiz_proctoring_recorder.dart';
import '../utils/quiz_ui_helper.dart';

/// Monochrome status / terminal outcome screens for [QuizTakeScreen].
class QuizTakeTerminalView extends StatelessWidget {
  final QuizTakeState state;
  final VoidCallback onExit;

  const QuizTakeTerminalView({
    super.key,
    required this.state,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == QuizTakeStatus.loading ||
        state.status == QuizTakeStatus.proctoringPreparing ||
        state.status == QuizTakeStatus.submitting) {
      final l10n = context.l10n;
      final label = switch (state.status) {
        QuizTakeStatus.proctoringPreparing =>
          l10n.classworkQuizProctoringPreparing,
        QuizTakeStatus.submitting =>
          state.isAutoSubmitting
              ? l10n.classworkQuizAutoSubmittingStatus
              : l10n.classworkQuizSubmittingStatus,
        _ => l10n.loading,
      };
      return Align(
        alignment: AppLayout.opticalCenterAlignment,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppLoadingStatusView(
            message: label,
            icon: state.status == QuizTakeStatus.proctoringPreparing
                ? AppIcons.videocam
                : AppIcons.timer,
          ),
        ),
      );
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ({Widget badge, String title, String message, Key cardKey}) config =
        switch (state.status) {
          QuizTakeStatus.submitted => (
            badge: const AppHeaderBadge.success(),
            title: l10n.classworkQuizSubmittedTitle,
            message: state.wasAutoSubmitted
                ? l10n.classworkQuizAutoSubmittedMessage
                : l10n.classworkQuizSubmittedMessage,
            cardKey: const Key('quiz_take_submitted_card'),
          ),
          QuizTakeStatus.timeExpiredEmpty => (
            badge: const AppHeaderBadge.solidCircle(icon: AppIcons.timer),
            title: l10n.classworkQuizTimeExpiredEmptyTitle,
            message: l10n.classworkQuizTimeExpiredEmptyMessage,
            cardKey: const Key('quiz_take_expired_empty_card'),
          ),
          QuizTakeStatus.terminatedCheating => (
            badge: AppHeaderBadge.solidCircle(
              icon: AppIcons.videocamOff,
              backgroundColor: theme.colorScheme.error,
              iconColor: theme.colorScheme.onError,
            ),
            title: l10n.classworkQuizTerminatedTitle,
            message: l10n.classworkQuizTerminatedMessage,
            cardKey: const Key('quiz_take_terminated_card'),
          ),
          _ => (
            badge: AppHeaderBadge.solidCircle(
              icon: state.recorderErrorKind != null
                  ? AppIcons.videocamOff
                  : AppIcons.statusError,
              backgroundColor: theme.colorScheme.error,
              iconColor: theme.colorScheme.onError,
            ),
            title: l10n.classworkQuizzesLoadErrorTitle,
            message: _resolveTerminalError(context),
            cardKey: const Key('quiz_take_error_card'),
          ),
        };

    return Align(
      alignment: AppLayout.opticalCenterAlignment,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AppContentCard(
            key: config.cardKey,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: config.badge),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  config.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  config.message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppActionButton(
                  key: const Key('quiz_take_return_button'),
                  label: l10n.classworkQuizReturnToClasswork,
                  onPressed: onExit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _resolveTerminalError(BuildContext context) {
    final l10n = context.l10n;
    switch (state.recorderErrorKind) {
      case QuizRecorderErrorKind.permissionDenied:
        return l10n.classworkQuizCameraPermissionDenied;
      case QuizRecorderErrorKind.noCameraAvailable:
      case QuizRecorderErrorKind.initializationFailed:
      case QuizRecorderErrorKind.recordingFailed:
        return l10n.classworkQuizCameraInitFailed;
      case null:
        return QuizUiHelper.resolveError(
          state.errorCode,
          state.errorMessage,
          l10n,
        );
    }
  }
}
