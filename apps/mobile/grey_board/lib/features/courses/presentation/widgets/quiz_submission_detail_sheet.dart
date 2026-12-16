import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/quiz_submission.dart';
import '../bloc/quiz_submissions_bloc.dart';
import '../bloc/quiz_submissions_event.dart';
import '../bloc/quiz_submissions_state.dart';
import '../utils/classwork_ui_helper.dart';
import '../utils/quiz_ui_helper.dart';
import 'classwork_skeleton.dart';
import 'quiz_submission_detail_questions_section.dart';

/// Modal sheet displaying a student's quiz attempt (`totalScore / quizTotalPoints`),
/// per-question MCQ & written breakdown with inline written answer grading,
/// and an overall score override footer.
class QuizSubmissionDetailSheet extends StatefulWidget {
  final QuizSubmissionsBloc bloc;
  final QuizSubmissionListItem item;
  final MediaUrlResolver mediaUrlResolver;

  const QuizSubmissionDetailSheet({
    super.key,
    required this.bloc,
    required this.item,
    this.mediaUrlResolver = const MediaUrlResolver(),
  });

  static Future<void> showAndGrade(
    BuildContext context, {
    required QuizSubmissionsBloc bloc,
    required QuizSubmissionListItem item,
    MediaUrlResolver mediaUrlResolver = const MediaUrlResolver(),
  }) async {
    final l10n = context.l10n;
    final savedOverall = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkSubmissionDetailTitle,
      child: QuizSubmissionDetailSheet(
        bloc: bloc,
        item: item,
        mediaUrlResolver: mediaUrlResolver,
      ),
    );
    if (savedOverall == true && context.mounted) {
      SnackBarUtils.showSuccess(
        context,
        l10n.classworkQuizOverallGradeSavedToast,
      );
      if (!bloc.isClosed) {
        bloc.add(const QuizSubmissionsFeedbackCleared());
      }
    }
  }

  @override
  State<QuizSubmissionDetailSheet> createState() =>
      _QuizSubmissionDetailSheetState();
}

class _QuizSubmissionDetailSheetState extends State<QuizSubmissionDetailSheet> {
  final _overallFormKey = GlobalKey<FormState>();
  late final TextEditingController _overallController;
  double? _baselineOverall;
  bool _userEditedOverall = false;

  @override
  void initState() {
    super.initState();
    _overallController = TextEditingController();
    _overallController.addListener(_onOverallChanged);
    widget.bloc.add(QuizSubmissionDetailRequested(widget.item.submissionId));
  }

  void _onOverallChanged() {
    if (!mounted) return;
    setState(() => _userEditedOverall = true);
  }

  void _syncOverallController(double? score) {
    _baselineOverall = score;
    _userEditedOverall = false;
    _overallController.removeListener(_onOverallChanged);
    _overallController.text = score != null
        ? QuizUiHelper.formatNumericValue(score)
        : '';
    _overallController.addListener(_onOverallChanged);
  }

  @override
  void dispose() {
    _overallController.removeListener(_onOverallChanged);
    _overallController.dispose();
    if (!widget.bloc.isClosed) {
      widget.bloc.add(const QuizSubmissionDetailCleared());
    }
    super.dispose();
  }

  bool _hasValidChangedOverallScore(QuizSubmissionsState state) {
    if (!state.canGrade) return false;
    final parsed = ArabicNumberUtils.tryParseDouble(_overallController.text);
    final maxPoints =
        state.selectedDetail?.quizTotalPoints ?? state.quiz?.totalPoints;
    if (parsed == null ||
        parsed < 0 ||
        (maxPoints != null && maxPoints > 0 && parsed > maxPoints)) {
      return false;
    }
    final baseline = state.selectedDetail?.totalScore ?? _baselineOverall;
    return baseline == null || (parsed - baseline).abs() > 1e-6;
  }

  void _saveOverallGrade(QuizSubmissionsState state) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_overallFormKey.currentState?.validate() ?? false)) return;
    if (!_hasValidChangedOverallScore(state)) return;
    final parsed = ArabicNumberUtils.tryParseDouble(_overallController.text)!;
    widget.bloc.add(
      QuizOverallGradeSubmitted(
        submissionId: widget.item.submissionId,
        score: parsed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return BlocProvider<QuizSubmissionsBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<QuizSubmissionsBloc, QuizSubmissionsState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.selectedDetail != curr.selectedDetail,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          final detailScore = state.selectedDetail?.totalScore;
          if (detailScore != null &&
              (_baselineOverall == null && !_userEditedOverall ||
                  state.answerGradeSaveSuccess)) {
            _syncOverallController(detailScore);
          }
          if (state.answerGradeSaveSuccess) {
            SnackBarUtils.showSuccess(
              context,
              l10n.classworkQuizAnswerGradeSavedToast,
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const QuizSubmissionsFeedbackCleared());
            }
            return;
          }
          if (state.overallGradeSaveSuccess) {
            Navigator.of(context).pop(true);
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(
              context,
              QuizUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const QuizSubmissionsFeedbackCleared());
            }
          }
        },
        builder: (context, state) {
          final detail = state.selectedDetail;
          final maxPoints = detail?.quizTotalPoints ?? state.quiz?.totalPoints;
          final maxLabel = maxPoints != null
              ? QuizUiHelper.formatNumericValue(maxPoints)
              : '100';
          final totalScoreLabel = detail?.totalScore != null
              ? QuizUiHelper.formatNumericValue(detail!.totalScore!)
              : '—';
          final pct =
              (detail?.totalScore != null && maxPoints != null && maxPoints > 0)
              ? ((detail!.totalScore! / maxPoints) * 100).clamp(0.0, 100.0)
              : null;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppContentCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    detail?.studentFullName ??
                                        widget.item.studentFullName,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  if ((detail?.studentIdInCourse ??
                                          widget.item.studentIdInCourse) !=
                                      null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      l10n.classworkStudentIdLabel(
                                        detail?.studentIdInCourse ??
                                            widget.item.studentIdInCourse!,
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    '\u2066${ClassworkUiHelper.formatDueDateTime(detail?.submissionDateTime ?? widget.item.submissionDateTime, localeTag)}\u2069',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.classworkQuizTotalScoreLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  l10n.classworkScoreFormat(
                                    totalScoreLabel,
                                    maxLabel,
                                  ),
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (pct != null)
                                  Text(
                                    l10n.classworkPercentValue(
                                      QuizUiHelper.formatNumericValue(pct),
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.isLoadingDetail && detail == null)
                        const ClassworkSkeletonList(itemCount: 2)
                      else if (state.detailError != null && detail == null)
                        EmptyStateIndicator(
                          icon: AppIcons.statusError,
                          title: l10n.classworkSubmissionsLoadErrorTitle,
                          message: state.detailError!,
                          actionText: l10n.retry,
                          onAction: () => widget.bloc.add(
                            QuizSubmissionDetailRequested(
                              widget.item.submissionId,
                              forceRefresh: true,
                            ),
                          ),
                        )
                      else if (detail != null) ...[
                        Form(
                          key: _overallFormKey,
                          child: AppNumberField(
                            key: const Key('quiz_overall_score_field'),
                            controller: _overallController,
                            label: l10n.classworkQuizOverallScoreLabel,
                            hint: l10n.classworkScoreHint(maxLabel),
                            width: double.infinity,
                            isRequired: true,
                            min: 0,
                            max: maxPoints != null && maxPoints > 0
                                ? maxPoints
                                : null,
                            maxDecimalPlaces: 2,
                            enabled:
                                state.canGrade && !state.isSavingOverallGrade,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        QuizSubmissionDetailQuestionsSection(
                          detail: detail,
                          state: state,
                          submissionId: widget.item.submissionId,
                          bloc: widget.bloc,
                          mediaUrlResolver: widget.mediaUrlResolver,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: !state.canGrade
                    ? AppActionButton(
                        key: const Key('quiz_detail_close_button'),
                        label: l10n.close,
                        variant: AppButtonVariant.outline,
                        isFullWidth: true,
                        onPressed: () => Navigator.of(context).pop(false),
                      )
                    : Row(
                        children: [
                          AppActionButton(
                            key: const Key('quiz_detail_close_button'),
                            label: l10n.close,
                            variant: AppButtonVariant.outline,
                            isFullWidth: false,
                            onPressed: state.isSavingOverallGrade
                                ? null
                                : () => Navigator.of(context).pop(false),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppActionButton(
                              key: const Key('quiz_detail_save_overall_button'),
                              label: l10n.classworkSaveGradeAction,
                              loadingLabel: l10n.classworkSavingGradeAction,
                              isLoading: state.isSavingOverallGrade,
                              onPressed:
                                  _hasValidChangedOverallScore(state) &&
                                      !state.isSavingOverallGrade
                                  ? () => _saveOverallGrade(state)
                                  : null,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
