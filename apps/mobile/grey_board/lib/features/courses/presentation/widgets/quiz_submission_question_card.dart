import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/quiz_submission.dart';
import '../utils/quiz_ui_helper.dart';

/// Monochrome question-by-question review card inside [QuizSubmissionDetailSheet],
/// supporting MCQ option comparison and inline per-answer written grading.
class QuizSubmissionQuestionCard extends StatefulWidget {
  final int displayIndex;
  final QuizSubmissionQuestion question;
  final bool canGrade;
  final bool isSavingAnswer;
  final MediaUrlResolver mediaUrlResolver;
  final ValueChanged<double>? onSaveAnswerScore;

  const QuizSubmissionQuestionCard({
    super.key,
    required this.displayIndex,
    required this.question,
    required this.canGrade,
    required this.isSavingAnswer,
    this.mediaUrlResolver = const MediaUrlResolver(),
    this.onSaveAnswerScore,
  });

  @override
  State<QuizSubmissionQuestionCard> createState() =>
      _QuizSubmissionQuestionCardState();
}

class _QuizSubmissionQuestionCardState
    extends State<QuizSubmissionQuestionCard> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  double? _baselineScore;

  @override
  void initState() {
    super.initState();
    _baselineScore =
        widget.question.score ?? widget.question.studentAnswer?.score;
    _scoreController = TextEditingController(
      text: _baselineScore != null
          ? QuizUiHelper.formatNumericValue(_baselineScore!)
          : '',
    );
    _scoreController.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant QuizSubmissionQuestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextBaseline =
        widget.question.score ?? widget.question.studentAnswer?.score;
    if (nextBaseline != _baselineScore) {
      _baselineScore = nextBaseline;
      _scoreController.removeListener(_onChanged);
      _scoreController.text = nextBaseline != null
          ? QuizUiHelper.formatNumericValue(nextBaseline)
          : '';
      _scoreController.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scoreController.removeListener(_onChanged);
    _scoreController.dispose();
    super.dispose();
  }

  bool get _hasValidChangedScore {
    if (!widget.canGrade || widget.question.studentAnswer == null) return false;
    final parsed = ArabicNumberUtils.tryParseDouble(_scoreController.text);
    if (parsed == null || parsed < 0 || parsed > widget.question.points) {
      return false;
    }
    return _baselineScore == null || (parsed - _baselineScore!).abs() > 1e-6;
  }

  void _submitScore() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_hasValidChangedScore || widget.onSaveAnswerScore == null) return;
    final parsed = ArabicNumberUtils.tryParseDouble(_scoreController.text)!;
    widget.onSaveAnswerScore!(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final q = widget.question;
    final currentScore = q.score ?? q.studentAnswer?.score;
    final imageUrl = widget.mediaUrlResolver.resolve(q.attachmentPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = (360 * dpr).round().clamp(320, 1280);

    return AppContentCard(
      key: Key('quiz_submission_question_${q.questionId}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.classworkQuizQuestionNumberLabel(
                    widget.displayIndex + 1,
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                currentScore != null
                    ? l10n.classworkScoreFormat(
                        QuizUiHelper.formatNumericValue(currentScore),
                        QuizUiHelper.formatNumericValue(q.points),
                      )
                    : l10n.classworkPointsBadge(
                        QuizUiHelper.formatNumericValue(q.points),
                      ),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            q.questionText,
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
                constraints: const BoxConstraints(maxHeight: 200),
                color: theme.colorScheme.surfaceContainerLow,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  cacheWidth: decodeWidth,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          if (q.questionType == QuizQuestionType.mcq)
            _buildMcqOptions(context)
          else
            _buildWrittenSection(context),
        ],
      ),
    );
  }

  Widget _buildMcqOptions(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final q = widget.question;
    final chosenIdx = q.studentAnswer?.chosenOptionIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var j = 0; j < q.options.length; j++) ...[
          if (j > 0) const SizedBox(height: AppSpacing.xs + 2),
          Builder(
            builder: (context) {
              final opt = q.options[j];
              final isSelected = chosenIdx == opt.orderIndex;
              final isCorrect =
                  opt.isCorrect || q.correctOptionIndex == opt.orderIndex;
              final isWrongChoice = isSelected && !isCorrect;
              final fill = isSelected || isCorrect
                  ? Color.alphaBlend(
                      (isWrongChoice
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary)
                          .withValues(alpha: 0.05),
                      theme.colorScheme.surfaceContainerLowest,
                    )
                  : theme.colorScheme.surfaceContainerLow;
              final borderColor = isWrongChoice
                  ? theme.colorScheme.error
                  : (isCorrect || isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant);

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: borderColor,
                    width: (isCorrect || isSelected) ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isCorrect
                          ? AppIcons.checkmarkCircle
                          : (isWrongChoice
                                ? AppIcons.close
                                : AppIcons.radioUnchecked),
                      size: 18,
                      color: isWrongChoice
                          ? theme.colorScheme.error
                          : (isCorrect
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        opt.optionText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: (isCorrect || isSelected)
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AppStatusBadge(
                        label: l10n.classworkQuizChosenAnswerBadge,
                        variant: isCorrect
                            ? AppStatusBadgeVariant.success
                            : AppStatusBadgeVariant.danger,
                      ),
                    ] else if (isCorrect) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AppStatusBadge(
                        label: l10n.classworkQuizCorrectOptionBadge,
                        variant: AppStatusBadgeVariant.success,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildWrittenSection(BuildContext context) {
    final l10n = context.l10n;
    final q = widget.question;
    final studentText = q.studentAnswer?.textAnswer?.trim() ?? '';
    final expectedText = q.correctAnswer?.trim() ?? '';
    final maxLabel = QuizUiHelper.formatNumericValue(q.points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AnswerCallout(
          label: l10n.classworkQuizStudentAnswerLabel,
          text: studentText.isNotEmpty
              ? studentText
              : l10n.classworkQuizNoAnswerProvided,
          muted: studentText.isEmpty,
        ),
        if (expectedText.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _AnswerCallout(
            label: l10n.classworkQuizReferenceAnswerLabel,
            text: expectedText,
            muted: false,
          ),
        ],
        if (q.studentAnswer != null) ...[
          const SizedBox(height: AppSpacing.md),
          Form(
            key: _formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AppNumberField(
                    key: Key('quiz_answer_score_field_${q.questionId}'),
                    controller: _scoreController,
                    label: l10n.classworkScoreLabel,
                    hint: l10n.classworkScoreHint(maxLabel),
                    width: double.infinity,
                    isRequired: true,
                    min: 0,
                    max: q.points,
                    maxDecimalPlaces: 2,
                    enabled: widget.canGrade && !widget.isSavingAnswer,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppActionButton(
                  key: Key('quiz_answer_save_btn_${q.questionId}'),
                  label: l10n.classworkQuizSaveAnswerScoreAction,
                  loadingLabel: l10n.classworkSavingGradeAction,
                  isFullWidth: false,
                  isLoading: widget.isSavingAnswer,
                  onPressed: _hasValidChangedScore && !widget.isSavingAnswer
                      ? _submitScore
                      : null,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AnswerCallout extends StatelessWidget {
  final String label;
  final String text;
  final bool muted;

  const _AnswerCallout({
    required this.label,
    required this.text,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: muted
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
