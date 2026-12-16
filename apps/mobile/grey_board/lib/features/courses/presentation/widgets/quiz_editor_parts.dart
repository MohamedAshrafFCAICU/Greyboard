import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_event.dart';
import '../bloc/course_quizzes_state.dart';
import '../utils/quiz_ui_helper.dart';

/// Bridges [CourseQuizzesBloc] listener transitions out of [QuizEditorSheet].
class QuizEditorBlocShell extends StatelessWidget {
  final CourseQuizzesBloc bloc;
  final Widget Function(BuildContext context, CourseQuizzesState state) builder;

  const QuizEditorBlocShell({
    super.key,
    required this.bloc,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider<CourseQuizzesBloc>.value(
      value: bloc,
      child: BlocConsumer<CourseQuizzesBloc, CourseQuizzesState>(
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
            bloc.add(const CourseQuizzesFeedbackCleared());
            return;
          }
          if (state.actionError != null &&
              state.actionError!.isNotEmpty &&
              state.editorFieldErrors.isEmpty) {
            SnackBarUtils.showError(
              context,
              QuizUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            bloc.add(const CourseQuizzesFeedbackCleared());
          }
        },
        builder: builder,
      ),
    );
  }
}

/// Bottom action footer for [QuizEditorSheet].
class QuizEditorActionBar extends StatelessWidget {
  final bool isEditMode;
  final bool isSubmitting;
  final bool canSubmit;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  const QuizEditorActionBar({
    super.key,
    required this.isEditMode,
    required this.isSubmitting,
    this.canSubmit = true,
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
            key: const Key('quiz_editor_cancel_button'),
            label: l10n.cancel,
            variant: AppButtonVariant.outline,
            isFullWidth: false,
            onPressed: isSubmitting ? null : onCancel,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppActionButton(
              key: const Key('quiz_editor_submit_button'),
              label: isEditMode
                  ? l10n.saveChangesAction
                  : l10n.classworkCreateQuizTitle,
              loadingLabel: isEditMode
                  ? l10n.savingChangesAction
                  : l10n.classworkCreatingAction,
              isLoading: isSubmitting,
              shrinkLabelToFit: true,
              onPressed: canSubmit && !isSubmitting ? onSubmit : null,
            ),
          ),
        ],
      ),
    );
  }
}
