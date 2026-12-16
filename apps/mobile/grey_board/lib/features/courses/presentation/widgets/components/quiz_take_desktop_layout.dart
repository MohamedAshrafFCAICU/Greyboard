import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/media_url_resolver.dart';
import '../../bloc/quiz_take_state.dart';
import '../../utils/quiz_proctoring_recorder.dart';
import '../quiz_take_active_body.dart';

/// Landscape tablet & desktop (>= 1024px) layout for `QuizTakeScreen`.
class QuizTakeDesktopLayout extends StatelessWidget {
  final QuizTakeState state;
  final IQuizProctoringRecorder recorder;
  final MediaUrlResolver mediaUrlResolver;
  final VoidCallback onCancelConsent;
  final VoidCallback onAcceptConsent;
  final VoidCallback onExit;
  final void Function(String questionId, int optionIndex) onSelectMcq;
  final void Function(String questionId, String text) onChangeWritten;
  final VoidCallback onSubmit;

  const QuizTakeDesktopLayout({
    super.key,
    required this.state,
    required this.recorder,
    required this.mediaUrlResolver,
    required this.onCancelConsent,
    required this.onAcceptConsent,
    required this.onExit,
    required this.onSelectMcq,
    required this.onChangeWritten,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return QuizTakeResponsiveBody(
      state: state,
      recorder: recorder,
      mediaUrlResolver: mediaUrlResolver,
      maxWidth: 960,
      horizontalPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
      onCancelConsent: onCancelConsent,
      onAcceptConsent: onAcceptConsent,
      onExit: onExit,
      onSelectMcq: onSelectMcq,
      onChangeWritten: onChangeWritten,
      onSubmit: onSubmit,
    );
  }
}
