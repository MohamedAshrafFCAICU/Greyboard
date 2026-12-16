import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../domain/entities/course_quiz.dart';
import '../bloc/quiz_take_state.dart';
import '../utils/quiz_proctoring_recorder.dart';
import '../utils/quiz_ui_helper.dart';
import 'quiz_proctoring_consent_view.dart';
import 'quiz_take_camera_pill.dart';
import 'quiz_take_question_card.dart';
import 'quiz_take_status_views.dart';
import 'quiz_take_timer_bar.dart';

/// Shared responsive body container for [QuizTakeScreen] across mobile/tablet/desktop.
class QuizTakeResponsiveBody extends StatelessWidget {
  final QuizTakeState state;
  final IQuizProctoringRecorder recorder;
  final MediaUrlResolver mediaUrlResolver;
  final double maxWidth;
  final EdgeInsetsGeometry horizontalPadding;
  final VoidCallback onCancelConsent;
  final VoidCallback onAcceptConsent;
  final VoidCallback onExit;
  final void Function(String questionId, int optionIndex) onSelectMcq;
  final void Function(String questionId, String text) onChangeWritten;
  final VoidCallback onSubmit;

  const QuizTakeResponsiveBody({
    super.key,
    required this.state,
    required this.recorder,
    required this.mediaUrlResolver,
    required this.maxWidth,
    required this.horizontalPadding,
    required this.onCancelConsent,
    required this.onAcceptConsent,
    required this.onExit,
    required this.onSelectMcq,
    required this.onChangeWritten,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == QuizTakeStatus.consentRequired) {
      return QuizProctoringConsentView(
        summary: state.summary,
        onCancel: onCancelConsent,
        onConfirm: onAcceptConsent,
      );
    }

    if (state.status != QuizTakeStatus.active) {
      return QuizTakeTerminalView(state: state, onExit: onExit);
    }

    final detail = state.detail;
    if (detail == null) {
      return QuizTakeTerminalView(state: state, onExit: onExit);
    }

    final theme = Theme.of(context);
    final l10n = context.l10n;
    final questions = detail.questions;
    final isSubmitting = state.status == QuizTakeStatus.submitting;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: horizontalPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.sm),
              QuizTakeTimerBar(
                remainingSeconds: state.remainingSeconds,
                endAtUtc: state.endAtUtc,
                answeredCount: state.answeredCount,
                totalQuestions: state.totalQuestions,
              ),
              if (state.enableCheatDetection && state.isRecordingActive) ...[
                const SizedBox(height: AppSpacing.sm),
                QuizTakeCameraPill(recorder: recorder),
              ],
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: AppLayout.subScreenBottomClearance(context),
                  ),
                  children: [
                    if (detail.summary.description != null &&
                        detail.summary.description!.trim().isNotEmpty) ...[
                      Text(
                        detail.summary.description!.trim(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    for (var i = 0; i < questions.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.md),
                      _buildQuestionItem(i, questions[i], !isSubmitting),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      '${l10n.classworkQuizAnsweredProgress(state.answeredCount, state.totalQuestions)} · ${l10n.classworkPointsBadge(QuizUiHelper.formatNumericValue(detail.summary.totalPoints))}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppActionButton(
                      key: const Key('quiz_take_submit_button'),
                      label: l10n.classworkQuizSubmitAction,
                      isLoading: isSubmitting,
                      onPressed: isSubmitting ? null : onSubmit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionItem(int index, QuizQuestion question, bool enabled) {
    return QuizTakeQuestionCard(
      index: index,
      question: question,
      chosenOptionIndex: state.mcqAnswers[question.id],
      writtenAnswer: state.writtenAnswers[question.id] ?? '',
      enabled: enabled,
      mediaUrlResolver: mediaUrlResolver,
      onMcqSelected: (optIndex) => onSelectMcq(question.id, optIndex),
      onWrittenChanged: (txt) => onChangeWritten(question.id, txt),
    );
  }
}
