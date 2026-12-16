import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/course_quizzes_state.dart';
import '../utils/quiz_ui_helper.dart';

/// Primary metadata fields & proctoring/behavior toggles for [QuizEditorSheet].
class QuizEditorMetadataSection extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController durationController;
  final DateTime startLocal;
  final String? startDateError;
  final bool randomizeQuestions;
  final bool showCorrectAnswers;
  final bool enableAutoGradingForWritten;
  final bool enableCheatDetection;
  final bool canToggleCheatDetection;
  final bool showCheatDetectionEndedNote;
  final CourseQuizzesState state;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickStartTime;
  final ValueChanged<bool> onRandomizeChanged;
  final ValueChanged<bool> onShowAnswersChanged;
  final ValueChanged<bool> onAutoGradeWrittenChanged;
  final ValueChanged<bool> onCheatDetectionChanged;

  const QuizEditorMetadataSection({
    super.key,
    required this.titleController,
    required this.descriptionController,
    required this.durationController,
    required this.startLocal,
    required this.startDateError,
    required this.randomizeQuestions,
    required this.showCorrectAnswers,
    required this.enableAutoGradingForWritten,
    required this.enableCheatDetection,
    required this.canToggleCheatDetection,
    required this.showCheatDetectionEndedNote,
    required this.state,
    required this.onPickStartDate,
    required this.onPickStartTime,
    required this.onRandomizeChanged,
    required this.onShowAnswersChanged,
    required this.onAutoGradeWrittenChanged,
    required this.onCheatDetectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final enabled = !state.isSubmitting;
    final effectiveStartError =
        startDateError ?? state.firstEditorFieldError('startDateTime');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTextField(
          key: const Key('quiz_title_field'),
          controller: titleController,
          label: l10n.classworkTitleLabel,
          hintText: l10n.classworkQuizTitleHint,
          textInputAction: TextInputAction.next,
          maxLength: QuizUiHelper.maxTitleLength,
          hideCounter: true,
          enabled: enabled,
          errorText: state.firstEditorFieldError('title'),
          validator: (v) {
            final trimmed = v?.trim() ?? '';
            if (trimmed.isEmpty) return l10n.classworkTitleRequiredError;
            if (trimmed.length > QuizUiHelper.maxTitleLength) {
              return l10n.classworkTitleMaxLengthError(
                QuizUiHelper.maxTitleLength,
              );
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const Key('quiz_description_field'),
          controller: descriptionController,
          label: l10n.classworkQuizDescriptionLabel,
          hintText: l10n.classworkQuizDescriptionHint,
          minLines: 2,
          maxLines: 4,
          maxLength: QuizUiHelper.maxDescriptionLength,
          hideCounter: true,
          enabled: enabled,
          errorText: state.firstEditorFieldError('description'),
          validator: (v) {
            final trimmed = v?.trim() ?? '';
            if (trimmed.length > QuizUiHelper.maxDescriptionLength) {
              return l10n.classworkInstructionsMaxLengthError(
                QuizUiHelper.maxDescriptionLength,
              );
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.md),
        _QuizStartDateTimeRow(
          startLocal: startLocal,
          errorText: effectiveStartError,
          enabled: enabled,
          onPickDate: onPickStartDate,
          onPickTime: onPickStartTime,
        ),
        const SizedBox(height: AppSpacing.md),
        AppNumberField(
          key: const Key('quiz_duration_field'),
          controller: durationController,
          label: l10n.classworkQuizDurationLabel,
          hint: l10n.classworkQuizDurationHint,
          width: double.infinity,
          isRequired: true,
          allowDecimal: false,
          min: 0,
          exclusiveMin: true,
          enabled: enabled,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.md),
        AppContentCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile.adaptive(
                key: const Key('quiz_randomize_switch'),
                title: Text(
                  l10n.classworkQuizRandomizeLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: randomizeQuestions,
                onChanged: enabled ? onRandomizeChanged : null,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                key: const Key('quiz_show_answers_switch'),
                title: Text(
                  l10n.classworkQuizShowAnswersLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: showCorrectAnswers,
                onChanged: enabled ? onShowAnswersChanged : null,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                key: const Key('quiz_auto_grade_written_switch'),
                title: Text(
                  l10n.classworkQuizAutoGradeWrittenLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: enableAutoGradingForWritten,
                onChanged: enabled ? onAutoGradeWrittenChanged : null,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                key: const Key('quiz_cheat_detection_switch'),
                title: Text(
                  l10n.classworkQuizCheatDetectionLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  showCheatDetectionEndedNote
                      ? l10n.classworkQuizCheatDetectionEndedNote
                      : l10n.classworkQuizCheatDetectionHelper,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: enableCheatDetection,
                onChanged: enabled && canToggleCheatDetection
                    ? onCheatDetectionChanged
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuizStartDateTimeRow extends StatelessWidget {
  final DateTime startLocal;
  final String? errorText;
  final bool enabled;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  const _QuizStartDateTimeRow({
    required this.startLocal,
    required this.errorText,
    required this.enabled,
    required this.onPickDate,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final timeFormatted = DateFormat.jm(localeTag).format(startLocal);
    final isOled = theme.isOled;
    final isDark = theme.isDark;
    final fill = isOled
        ? AppColors.oledInputFill
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final borderColor = errorText != null && errorText!.trim().isNotEmpty
        ? theme.colorScheme.error
        : (isOled
              ? AppColors.oledBorder
              : (isDark ? theme.colorScheme.outline : AppColors.lightBorder));

    return LayoutBuilder(
      builder: (context, constraints) => AppResponsiveFieldPair(
        sideBySide: constraints.maxWidth >= 320,
        first: AppDatePickerField(
          fieldKey: const Key('quiz_start_date_field'),
          label: l10n.classworkQuizStartDateLabel,
          hint: l10n.classworkSelectDateHint,
          selectedDate: startLocal,
          errorText: errorText,
          enabled: enabled,
          onTap: onPickDate,
        ),
        second: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.classworkQuizStartTimeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Opacity(
              opacity: enabled ? 1.0 : 0.6,
              child: InkWell(
                key: const Key('quiz_start_time_field'),
                onTap: enabled ? onPickTime : null,
                borderRadius: BorderRadius.circular(14.0),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52.0),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14.0,
                  ),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.clock,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '\u2066$timeFormatted\u2069',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 15.5,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
