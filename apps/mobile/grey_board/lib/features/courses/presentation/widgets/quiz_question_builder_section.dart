import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';
import 'quiz_editor_draft.dart';
import 'quiz_question_card.dart';

/// Dynamic question & option builder section inside [QuizEditorSheet].
class QuizQuestionBuilderSection extends StatelessWidget {
  final List<QuizQuestionDraft> questions;
  final double totalPoints;
  final String? sectionError;
  final bool enabled;
  final VoidCallback onAddQuestion;
  final ValueChanged<int> onRemoveQuestion;
  final void Function(int oldIndex, int newIndex) onMoveQuestion;
  final void Function(int index, QuizQuestionType type) onQuestionTypeChanged;
  final VoidCallback onPointsChanged;
  final ValueChanged<int> onPickQuestionImage;
  final ValueChanged<int> onRemoveQuestionImage;
  final void Function(int questionIndex, int optionIndex) onSelectCorrectOption;
  final ValueChanged<int> onAddOption;
  final void Function(int questionIndex, int optionIndex) onRemoveOption;

  const QuizQuestionBuilderSection({
    super.key,
    required this.questions,
    required this.totalPoints,
    this.sectionError,
    required this.enabled,
    required this.onAddQuestion,
    required this.onRemoveQuestion,
    required this.onMoveQuestion,
    required this.onQuestionTypeChanged,
    required this.onPointsChanged,
    required this.onPickQuestionImage,
    required this.onRemoveQuestionImage,
    required this.onSelectCorrectOption,
    required this.onAddOption,
    required this.onRemoveOption,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.classworkQuizQuestionsSectionTitle(questions.length),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            AppStatusBadge(
              key: const Key('quiz_total_points_badge'),
              label: l10n.classworkQuizTotalPointsSummary(
                QuizUiHelper.formatNumericValue(totalPoints),
              ),
              variant: AppStatusBadgeVariant.neutral,
            ),
          ],
        ),
        if (sectionError != null && sectionError!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            sectionError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < questions.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          QuizQuestionCard(
            index: i,
            totalCount: questions.length,
            draft: questions[i],
            enabled: enabled,
            onRemove: () => onRemoveQuestion(i),
            onMoveUp: i > 0 ? () => onMoveQuestion(i, i - 1) : null,
            onMoveDown: i < questions.length - 1
                ? () => onMoveQuestion(i, i + 1)
                : null,
            onTypeChanged: (t) => onQuestionTypeChanged(i, t),
            onPointsChanged: onPointsChanged,
            onPickImage: () => onPickQuestionImage(i),
            onRemoveImage: () => onRemoveQuestionImage(i),
            onSelectCorrectOption: (optIdx) => onSelectCorrectOption(i, optIdx),
            onAddOption: () => onAddOption(i),
            onRemoveOption: (optIdx) => onRemoveOption(i, optIdx),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppActionButton(
          key: const Key('quiz_add_question_button'),
          label: l10n.classworkQuizAddQuestionAction,
          variant: AppButtonVariant.outline,
          icon: AppIcons.add,
          onPressed: enabled ? onAddQuestion : null,
        ),
      ],
    );
  }
}
