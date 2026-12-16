import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/quiz_submission.dart';
import '../bloc/quiz_submissions_bloc.dart';
import '../bloc/quiz_submissions_event.dart';
import '../bloc/quiz_submissions_state.dart';
import 'quiz_submission_question_card.dart';

/// Grouped MCQ and Written question breakdown inside [QuizSubmissionDetailSheet].
class QuizSubmissionDetailQuestionsSection extends StatelessWidget {
  final QuizSubmissionDetail detail;
  final QuizSubmissionsState state;
  final String submissionId;
  final QuizSubmissionsBloc bloc;
  final MediaUrlResolver mediaUrlResolver;

  const QuizSubmissionDetailQuestionsSection({
    super.key,
    required this.detail,
    required this.state,
    required this.submissionId,
    required this.bloc,
    required this.mediaUrlResolver,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final mcqs = detail.questions
        .where((q) => q.questionType == QuizQuestionType.mcq)
        .toList(growable: false);
    final writtens = detail.questions
        .where((q) => q.questionType == QuizQuestionType.written)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mcqs.isNotEmpty) ...[
          Text(
            l10n.classworkQuizMcqSectionTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < mcqs.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
            QuizSubmissionQuestionCard(
              displayIndex: i,
              question: mcqs[i],
              canGrade: state.canGrade,
              isSavingAnswer: false,
              mediaUrlResolver: mediaUrlResolver,
            ),
          ],
        ],
        if (writtens.isNotEmpty) ...[
          if (mcqs.isNotEmpty) const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.classworkQuizWrittenSectionTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < writtens.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
            Builder(
              builder: (context) {
                final q = writtens[i];
                final ansId = q.studentAnswer?.answerId;
                return QuizSubmissionQuestionCard(
                  displayIndex: i,
                  question: q,
                  canGrade: state.canGrade,
                  isSavingAnswer:
                      ansId != null && state.savingAnswerIds.contains(ansId),
                  mediaUrlResolver: mediaUrlResolver,
                  onSaveAnswerScore: ansId == null
                      ? null
                      : (score) => bloc.add(
                          QuizAnswerGradeSubmitted(
                            submissionId: submissionId,
                            answerId: ansId,
                            score: score,
                          ),
                        ),
                );
              },
            ),
          ],
        ],
      ],
    );
  }
}
