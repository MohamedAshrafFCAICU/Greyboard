import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../utils/classwork_ui_helper.dart';
import 'assignment_editor_parts.dart';

/// Bridges [ClassworkBloc] editor listener transitions cleanly out of [AssignmentEditorSheet].
class AssignmentEditorBlocShell extends StatelessWidget {
  final ClassworkBloc bloc;
  final Widget Function(BuildContext context, ClassworkState state) builder;

  const AssignmentEditorBlocShell({
    super.key,
    required this.bloc,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider<ClassworkBloc>.value(
      value: bloc,
      child: BlocConsumer<ClassworkBloc, ClassworkState>(
        listenWhen: (prev, curr) =>
            prev.editorSuccess != curr.editorSuccess ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.actionTimestamp != curr.actionTimestamp,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          if (state.editorSuccess) {
            Navigator.of(context).pop(true);
            return;
          }
          if (state.editorMediaErrorCode != null) {
            SnackBarUtils.showError(
              context,
              l10n.attachmentInputErrorMessage(state.editorMediaErrorCode!),
            );
            bloc.add(const ClassworkFeedbackCleared());
            return;
          }
          if (state.actionError != null &&
              state.actionError!.isNotEmpty &&
              state.editorFieldErrors.isEmpty) {
            SnackBarUtils.showError(
              context,
              ClassworkUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            bloc.add(const ClassworkFeedbackCleared());
          }
        },
        builder: builder,
      ),
    );
  }
}

/// Monochrome notice displayed when editing an assignment whose deadline passed.
class AssignmentPastDueEditBanner extends StatelessWidget {
  const AssignmentPastDueEditBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppContentCard(
        borderColor: theme.colorScheme.outline,
        padding: const EdgeInsets.all(AppSpacing.sm + 4),
        child: Row(
          children: [
            Icon(
              AppIcons.statusInfo,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                context.l10n.classworkPastDueEditHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Primary title, instructions, due date/time, and max points inputs.
class AssignmentPrimaryFieldsSection extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController instructionsController;
  final TextEditingController maxPointsController;
  final DateTime dueLocal;
  final String? dueDateError;
  final ClassworkState state;
  final VoidCallback onPickDueDate;
  final VoidCallback onPickDueTime;

  const AssignmentPrimaryFieldsSection({
    super.key,
    required this.titleController,
    required this.instructionsController,
    required this.maxPointsController,
    required this.dueLocal,
    required this.dueDateError,
    required this.state,
    required this.onPickDueDate,
    required this.onPickDueTime,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTextField(
          key: const Key('assignment_title_field'),
          controller: titleController,
          label: l10n.classworkTitleLabel,
          hintText: l10n.classworkTitleHint,
          textInputAction: TextInputAction.next,
          maxLength: ClassworkUiHelper.maxTitleLength,
          hideCounter: true,
          enabled: !state.isSubmitting,
          errorText: state.firstEditorFieldError('title'),
          validator: (v) {
            final trimmed = v?.trim() ?? '';
            if (trimmed.isEmpty) return l10n.classworkTitleRequiredError;
            if (trimmed.length > ClassworkUiHelper.maxTitleLength) {
              return l10n.classworkTitleMaxLengthError(
                ClassworkUiHelper.maxTitleLength,
              );
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const Key('assignment_instructions_field'),
          controller: instructionsController,
          label: l10n.classworkInstructionsLabel,
          hintText: l10n.classworkInstructionsHint,
          minLines: 3,
          maxLines: 6,
          maxLength: ClassworkUiHelper.maxInstructionsLength,
          hideCounter: true,
          enabled: !state.isSubmitting,
          errorText: state.firstEditorFieldError('instructions'),
          validator: (v) {
            final trimmed = v?.trim() ?? '';
            if (trimmed.length > ClassworkUiHelper.maxInstructionsLength) {
              return l10n.classworkInstructionsMaxLengthError(
                ClassworkUiHelper.maxInstructionsLength,
              );
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.md),
        AssignmentDueDateTimeRow(
          dueLocal: dueLocal,
          errorText: dueDateError ?? state.firstEditorFieldError('dueDate'),
          enabled: !state.isSubmitting,
          onPickDate: onPickDueDate,
          onPickTime: onPickDueTime,
        ),
        const SizedBox(height: AppSpacing.md),
        AppNumberField(
          key: const Key('assignment_max_points_field'),
          controller: maxPointsController,
          label: l10n.classworkMaxPointsLabel,
          hint: l10n.classworkMaxPointsHint,
          width: double.infinity,
          isRequired: true,
          min: 0,
          exclusiveMin: true,
          maxDecimalPlaces: 2,
          enabled: !state.isSubmitting,
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }
}

/// Expandable late-submission & plagiarism policy switches card (`220ms` easeOutCubic).
class AssignmentEditorPolicyCard extends StatelessWidget {
  final bool allowLateSubmission;
  final bool checkPlagiarism;
  final bool enabled;
  final TextEditingController lateDaysController;
  final TextEditingController latePercentController;
  final TextEditingController plagiarismThresholdController;
  final ValueChanged<bool> onAllowLateChanged;
  final ValueChanged<bool> onCheckPlagiarismChanged;

  const AssignmentEditorPolicyCard({
    super.key,
    required this.allowLateSubmission,
    required this.checkPlagiarism,
    required this.enabled,
    required this.lateDaysController,
    required this.latePercentController,
    required this.plagiarismThresholdController,
    required this.onAllowLateChanged,
    required this.onCheckPlagiarismChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppContentCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile.adaptive(
            key: const Key('assignment_allow_late_switch'),
            title: Text(
              l10n.classworkAllowLateLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            value: allowLateSubmission,
            onChanged: enabled ? onAllowLateChanged : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: allowLateSubmission
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: LayoutBuilder(
                        builder: (_, constraints) => AppResponsiveFieldPair(
                          sideBySide: constraints.maxWidth >= 320,
                          first: AppNumberField(
                            key: const Key('assignment_late_days_field'),
                            controller: lateDaysController,
                            label: l10n.classworkLatePenaltyDaysLabel,
                            hint: '3',
                            width: double.infinity,
                            allowDecimal: false,
                            isRequired: true,
                            min: 1,
                            max: 365,
                            enabled: enabled,
                          ),
                          second: AppNumberField(
                            key: const Key('assignment_late_percent_field'),
                            controller: latePercentController,
                            label: l10n.classworkLatePenaltyPercentLabel,
                            hint: '10',
                            width: double.infinity,
                            isRequired: true,
                            min: 0,
                            max: 100,
                            maxDecimalPlaces: 2,
                            enabled: enabled,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            key: const Key('assignment_check_plagiarism_switch'),
            title: Text(
              l10n.classworkCheckPlagiarismLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            value: checkPlagiarism,
            onChanged: enabled ? onCheckPlagiarismChanged : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: checkPlagiarism
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: AppNumberField(
                        key: const Key('assignment_plagiarism_threshold_field'),
                        controller: plagiarismThresholdController,
                        label: l10n.classworkPlagiarismThresholdLabel,
                        hint: '50',
                        width: double.infinity,
                        isRequired: true,
                        min: 0,
                        max: 100,
                        maxDecimalPlaces: 2,
                        enabled: enabled,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom action footer for [AssignmentEditorSheet].
class AssignmentEditorActionBar extends StatelessWidget {
  final bool isEditMode;
  final bool isSubmitting;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  const AssignmentEditorActionBar({
    super.key,
    required this.isEditMode,
    required this.isSubmitting,
    required this.onCancel,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          AppActionButton(
            key: const Key('assignment_editor_cancel_button'),
            label: l10n.cancel,
            variant: AppButtonVariant.outline,
            isFullWidth: false,
            onPressed: isSubmitting ? null : onCancel,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppActionButton(
              key: const Key('assignment_editor_submit_button'),
              label: isEditMode
                  ? l10n.saveChangesAction
                  : l10n.classworkCreateAction,
              loadingLabel: isEditMode
                  ? l10n.savingChangesAction
                  : l10n.classworkCreatingAction,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onSubmit,
            ),
          ),
        ],
      ),
    );
  }
}
