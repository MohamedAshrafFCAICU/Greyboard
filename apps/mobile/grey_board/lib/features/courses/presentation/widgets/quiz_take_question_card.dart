import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';

/// Monochrome interactive question card inside `QuizTakeScreen`.
class QuizTakeQuestionCard extends StatelessWidget {
  final int index;
  final QuizQuestion question;
  final int? chosenOptionIndex;
  final String writtenAnswer;
  final bool enabled;
  final MediaUrlResolver mediaUrlResolver;
  final ValueChanged<int> onMcqSelected;
  final ValueChanged<String> onWrittenChanged;

  const QuizTakeQuestionCard({
    super.key,
    required this.index,
    required this.question,
    this.chosenOptionIndex,
    this.writtenAnswer = '',
    this.enabled = true,
    required this.mediaUrlResolver,
    required this.onMcqSelected,
    required this.onWrittenChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final imageUrl = mediaUrlResolver.resolve(question.attachmentPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = (360 * dpr).round().clamp(320, 1280);

    return AppContentCard(
      key: Key('quiz_take_question_${question.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.classworkQuizQuestionNumberLabel(index + 1),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.classworkPointsBadge(
                  QuizUiHelper.formatNumericValue(question.points),
                ),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            question.questionText,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          if (imageUrl != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 120,
                  maxHeight: 220,
                ),
                color: theme.colorScheme.surfaceContainerLow,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  cacheWidth: decodeWidth,
                  frameBuilder: (context, child, frame, syncLoaded) {
                    if (syncLoaded) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: child,
                    );
                  },
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (question.questionType == QuizQuestionType.mcq)
            _McqOptionsGroup(
              questionId: question.id,
              options: question.options,
              chosenOptionIndex: chosenOptionIndex,
              enabled: enabled,
              onSelect: onMcqSelected,
            )
          else
            _WrittenAnswerField(
              fieldKey: Key('quiz_take_written_${question.id}'),
              initialText: writtenAnswer,
              enabled: enabled,
              onChanged: onWrittenChanged,
            ),
        ],
      ),
    );
  }
}

class _McqOptionsGroup extends StatelessWidget {
  final String questionId;
  final List<QuizOption> options;
  final int? chosenOptionIndex;
  final bool enabled;
  final ValueChanged<int> onSelect;

  const _McqOptionsGroup({
    required this.questionId,
    required this.options,
    required this.chosenOptionIndex,
    required this.enabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final selected = chosenOptionIndex == i;
              final fill = selected
                  ? Color.alphaBlend(
                      theme.colorScheme.primary.withValues(alpha: 0.05),
                      theme.colorScheme.surfaceContainerLowest,
                    )
                  : theme.colorScheme.surfaceContainerLow;
              return Material(
                color: fill,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: InkWell(
                  key: Key('quiz_take_opt_${questionId}_$i'),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: enabled ? () => onSelect(i) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: selected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? AppIcons.checkmarkCircle
                              : AppIcons.radioUnchecked,
                          size: 20,
                          color: selected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                        ),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(
                          child: Text(
                            options[i].optionText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _WrittenAnswerField extends StatefulWidget {
  final Key fieldKey;
  final String initialText;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _WrittenAnswerField({
    required this.fieldKey,
    required this.initialText,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<_WrittenAnswerField> createState() => _WrittenAnswerFieldState();
}

class _WrittenAnswerFieldState extends State<_WrittenAnswerField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      key: widget.fieldKey,
      controller: _controller,
      hintText: context.l10n.classworkQuizTextAnswerHint,
      minLines: 3,
      maxLines: 6,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
    );
  }
}
