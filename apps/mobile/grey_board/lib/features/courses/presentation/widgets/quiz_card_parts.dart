import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';

/// Concise monochrome policy & capability row inside an expanded [QuizCard].
class QuizExpandedPolicyLine extends StatelessWidget {
  final CourseQuiz quiz;

  const QuizExpandedPolicyLine({super.key, required this.quiz});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final muted = theme.colorScheme.onSurfaceVariant;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _PolicyCaption(
          icon: AppIcons.checklist,
          text: QuizUiHelper.quizTypeLabel(quiz.quizType, l10n),
          color: muted,
        ),
        if (quiz.enableAutoGradingForWrittenQuestions)
          _PolicyCaption(
            icon: AppIcons.autoGrade,
            text: l10n.classworkQuizPolicyAutoGradeWritten,
            color: muted,
          ),
        if (quiz.enableCheatDetection)
          _PolicyCaption(
            key: Key('quiz_camera_policy_${quiz.id}'),
            icon: AppIcons.videocam,
            text: l10n.classworkQuizPolicyCameraRecorded,
            color: muted,
          ),
      ],
    );
  }
}

class _PolicyCaption extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _PolicyCaption({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
