import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';

/// Monochrome read-only answer key sheet shown to students when
/// `showCorrectAnswers == true && hasEnded` (strictly Tier-1 RAM-only).
class QuizAnswerReviewSheet extends StatelessWidget {
  final QuizDetail quiz;
  final MediaUrlResolver? mediaUrlResolver;

  const QuizAnswerReviewSheet({
    super.key,
    required this.quiz,
    this.mediaUrlResolver,
  });

  static Future<void> show(
    BuildContext context, {
    required QuizDetail quiz,
    MediaUrlResolver? mediaUrlResolver,
  }) {
    return AppEditorSheet.show<void>(
      context: context,
      title: context.l10n.classworkQuizAnswerReviewTitle,
      child: QuizAnswerReviewSheet(
        quiz: quiz,
        mediaUrlResolver: mediaUrlResolver,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final resolver = mediaUrlResolver ?? const MediaUrlResolver();
    final questions = List<QuizQuestion>.of(quiz.questions)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            quiz.summary.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l10n.classworkQuizQuestionsCount(questions.length)} · ${l10n.classworkPointsBadge(QuizUiHelper.formatNumericValue(quiz.summary.totalPoints))}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < questions.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            _ReviewQuestionCard(
              index: i,
              question: questions[i],
              mediaUrlResolver: resolver,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  final int index;
  final QuizQuestion question;
  final MediaUrlResolver mediaUrlResolver;

  const _ReviewQuestionCard({
    required this.index,
    required this.question,
    required this.mediaUrlResolver,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final imageUrl = mediaUrlResolver.resolve(question.attachmentPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = (360 * dpr).round().clamp(320, 1280);

    return AppContentCard(
      key: Key('quiz_review_question_${question.id}'),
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
          if (question.questionType == QuizQuestionType.mcq)
            _buildMcqOptions(context)
          else
            _buildWrittenAnswer(context),
        ],
      ),
    );
  }

  Widget _buildMcqOptions(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var j = 0; j < question.options.length; j++) ...[
          if (j > 0) const SizedBox(height: AppSpacing.xs + 2),
          Builder(
            builder: (context) {
              final opt = question.options[j];
              final isCorrect =
                  opt.isCorrect || question.correctOptionIndex == j;
              final fill = isCorrect
                  ? Color.alphaBlend(
                      theme.colorScheme.primary.withValues(alpha: 0.05),
                      theme.colorScheme.surfaceContainerLowest,
                    )
                  : theme.colorScheme.surfaceContainerLow;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: isCorrect
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    width: isCorrect ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isCorrect
                          ? AppIcons.checkmarkCircle
                          : AppIcons.radioUnchecked,
                      size: 18,
                      color: isCorrect
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        opt.optionText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: isCorrect
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (isCorrect) ...[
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

  Widget _buildWrittenAnswer(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final answer = question.correctAnswer?.trim() ?? '';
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
            l10n.classworkQuizReferenceAnswerLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            answer.isNotEmpty ? answer : l10n.classworkQuizNoReferenceAnswer,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: answer.isNotEmpty
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
