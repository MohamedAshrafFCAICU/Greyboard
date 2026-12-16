import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/announcement_ui_helper.dart';
import 'quiz_editor_draft.dart';

/// Individual question & MCQ/Written configuration card inside [QuizQuestionBuilderSection].
class QuizQuestionCard extends StatelessWidget {
  final int index;
  final int totalCount;
  final QuizQuestionDraft draft;
  final bool enabled;
  final VoidCallback onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final ValueChanged<QuizQuestionType> onTypeChanged;
  final VoidCallback onPointsChanged;
  final VoidCallback onPickImage;
  final VoidCallback onRemoveImage;
  final ValueChanged<int> onSelectCorrectOption;
  final VoidCallback onAddOption;
  final ValueChanged<int> onRemoveOption;

  const QuizQuestionCard({
    super.key,
    required this.index,
    required this.totalCount,
    required this.draft,
    required this.enabled,
    required this.onRemove,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onTypeChanged,
    required this.onPointsChanged,
    required this.onPickImage,
    required this.onRemoveImage,
    required this.onSelectCorrectOption,
    required this.onAddOption,
    required this.onRemoveOption,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isMcq = draft.questionType == QuizQuestionType.mcq;

    return AppContentCard(
      key: Key('quiz_question_card_$index'),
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
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (totalCount > 1) ...[
                IconButton(
                  key: Key('quiz_q_up_$index'),
                  icon: const Icon(AppIcons.moveUp, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled ? onMoveUp : null,
                ),
                IconButton(
                  key: Key('quiz_q_down_$index'),
                  icon: const Icon(AppIcons.moveDown, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled ? onMoveDown : null,
                ),
                IconButton(
                  key: Key('quiz_q_delete_$index'),
                  icon: Icon(
                    AppIcons.trash,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled ? onRemove : null,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              _TypePill(
                key: Key('quiz_q_type_mcq_$index'),
                label: l10n.classworkQuizQuestionTypeMcq,
                selected: isMcq,
                onTap: enabled
                    ? () => onTypeChanged(QuizQuestionType.mcq)
                    : null,
              ),
              _TypePill(
                key: Key('quiz_q_type_written_$index'),
                label: l10n.classworkQuizQuestionTypeWritten,
                selected: !isMcq,
                onTap: enabled
                    ? () => onTypeChanged(QuizQuestionType.written)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            key: Key('quiz_q_text_$index'),
            controller: draft.textController,
            label: l10n.classworkQuizQuestionTextLabel,
            hintText: l10n.classworkQuizQuestionTextHint,
            minLines: 2,
            maxLines: 4,
            enabled: enabled,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return l10n.classworkQuizQuestionTextRequiredError;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppNumberField(
                  key: Key('quiz_q_points_$index'),
                  controller: draft.pointsController,
                  label: l10n.classworkQuizQuestionPointsLabel,
                  hint: '1',
                  width: double.infinity,
                  padding: EdgeInsets.zero,
                  isRequired: true,
                  min: 0,
                  exclusiveMin: true,
                  maxDecimalPlaces: 2,
                  enabled: enabled,
                  onChanged: (_) => onPointsChanged(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Visibility.maintain(
                      visible: false,
                      child: Text(
                        ' ',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppActionButton(
                      key: Key('quiz_q_image_btn_$index'),
                      label:
                          draft.pickedImageFile != null ||
                              (draft.existingAttachmentPath != null &&
                                  draft.existingAttachmentPath!.isNotEmpty)
                          ? l10n.classworkQuizReplaceImageAction
                          : l10n.classworkQuizAttachImageAction,
                      variant: AppButtonVariant.outline,
                      icon: AppIcons.photoLibrary,
                      height: 52.0,
                      shrinkLabelToFit: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      onPressed: enabled ? onPickImage : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (draft.pickedImageFile != null ||
              (draft.existingAttachmentPath != null &&
                  draft.existingAttachmentPath!.isNotEmpty)) ...[
            const SizedBox(height: AppSpacing.xs),
            _QuestionImageBanner(
              index: index,
              draft: draft,
              enabled: enabled,
              onRemove: onRemoveImage,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          if (isMcq)
            _McqOptionsEditor(
              questionIndex: index,
              draft: draft,
              enabled: enabled,
              onSelectCorrectOption: onSelectCorrectOption,
              onAddOption: onAddOption,
              onRemoveOption: onRemoveOption,
            )
          else
            AppTextField(
              key: Key('quiz_q_expected_$index'),
              controller: draft.expectedAnswerController,
              label: l10n.classworkQuizExpectedAnswerLabel,
              hintText: l10n.classworkQuizExpectedAnswerHint,
              minLines: 1,
              maxLines: 3,
              enabled: enabled,
            ),
        ],
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _TypePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45);
    final fg = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurfaceVariant;
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: 6,
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionImageBanner extends StatelessWidget {
  final int index;
  final QuizQuestionDraft draft;
  final bool enabled;
  final VoidCallback onRemove;

  const _QuestionImageBanner({
    required this.index,
    required this.draft,
    required this.enabled,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final picked = draft.pickedImageFile;
    final label = picked != null
        ? '\u2066${picked.fileName}\u2069 (${AnnouncementUiHelper.formatFileSize(picked.sizeBytes)})'
        : l10n.classworkQuizExistingImageLabel;
    return Container(
      key: Key('quiz_q_image_banner_$index'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm + 2,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.42,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Icon(AppIcons.fileImage, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            key: Key('quiz_q_image_remove_$index'),
            icon: const Icon(AppIcons.clear, size: 16),
            visualDensity: VisualDensity.compact,
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    );
  }
}

class _McqOptionsEditor extends StatelessWidget {
  final int questionIndex;
  final QuizQuestionDraft draft;
  final bool enabled;
  final ValueChanged<int> onSelectCorrectOption;
  final VoidCallback onAddOption;
  final ValueChanged<int> onRemoveOption;

  const _McqOptionsEditor({
    required this.questionIndex,
    required this.draft,
    required this.enabled,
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
        for (var j = 0; j < draft.options.length; j++) ...[
          if (j > 0) const SizedBox(height: AppSpacing.xs + 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconButton(
                key: Key('quiz_q_${questionIndex}_opt_radio_$j'),
                icon: Icon(
                  draft.correctOptionIndex == j
                      ? AppIcons.radioChecked
                      : AppIcons.radioUnchecked,
                  size: 20,
                  color: draft.correctOptionIndex == j
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: enabled ? () => onSelectCorrectOption(j) : null,
              ),
              Expanded(
                child: AppTextField(
                  key: Key('quiz_q_${questionIndex}_opt_text_$j'),
                  controller: draft.options[j].controller,
                  hintText: l10n.classworkQuizOptionLabel(j + 1),
                  enabled: enabled,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.classworkQuizOptionRequiredError;
                    }
                    return null;
                  },
                ),
              ),
              if (draft.options.length > 2)
                IconButton(
                  key: Key('quiz_q_${questionIndex}_opt_remove_$j'),
                  icon: const Icon(AppIcons.clear, size: 18),
                  onPressed: enabled ? () => onRemoveOption(j) : null,
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xs + 2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: Key('quiz_q_${questionIndex}_add_opt'),
            onPressed: enabled ? onAddOption : null,
            icon: const Icon(AppIcons.add, size: 16),
            label: Text(l10n.classworkQuizAddOptionAction),
          ),
        ),
      ],
    );
  }
}
