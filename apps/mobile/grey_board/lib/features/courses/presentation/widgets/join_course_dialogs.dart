import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/join_course_bloc.dart';
import '../bloc/join_course_event.dart';
import '../bloc/join_course_state.dart';
import '../utils/course_ui_helper.dart';

/// Shows the manual Student ID modal while keeping [JoinCourseSheet] open.
///
/// Reacts to [JoinCourseState.studentIdError] inline when the server rejects a
/// taken ID (`422` `StudentIdTaken`) without closing the dialog prematurely.
Future<void> showStudentIdPromptDialog(
  BuildContext context, {
  required JoinCourseBloc bloc,
}) async {
  await showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.54),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogCtx, _, _) => _SingleFieldPromptDialog(
      bloc: bloc,
      fieldKey: const Key('join_student_id_field'),
      icon: AppIcons.badge,
      shouldAutoPop: (prev, curr) =>
          prev.pendingStudentIdInput != null &&
          curr.pendingStudentIdInput == null,
      titleBuilder: (ctx, _) => ctx.l10n.studentIdDialogTitle,
      messageBuilder: (ctx, _) => ctx.l10n.studentIdDialogMessage,
      labelBuilder: (ctx) => ctx.l10n.studentIdLabel,
      hintBuilder: (ctx) => ctx.l10n.studentIdHint,
      errorTextBuilder: (state) => state.studentIdError,
      isLoadingBuilder: (state) => state.isSubmittingStudentId,
      validator: (ctx, value) {
        final l10n = ctx.l10n;
        final trimmed = value.trim();
        if (trimmed.isEmpty ||
            trimmed.length > CourseUiHelper.maxStudentIdLength) {
          return l10n.validationStudentIdRequired;
        }
        return null;
      },
      onSubmit: (value) => bloc.add(JoinStudentIdSubmitted(value)),
      onDismiss: () => bloc.add(const JoinStudentIdPromptDismissed()),
    ),
  );
  if (bloc.state.pendingStudentIdInput != null) {
    bloc.add(const JoinStudentIdPromptDismissed());
  }
}

/// Fallback Entry Code modal if a course specifically requires a code.
Future<void> showEntryCodePromptDialog(
  BuildContext context, {
  required JoinCourseBloc bloc,
}) async {
  await showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.54),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogCtx, _, _) => _SingleFieldPromptDialog(
      bloc: bloc,
      fieldKey: const Key('join_entry_code_field'),
      icon: AppIcons.key,
      shouldAutoPop: (prev, curr) =>
          prev.pendingEntryCodeCourse != null &&
          curr.pendingEntryCodeCourse == null,
      titleBuilder: (ctx, _) => ctx.l10n.entryCodeDialogTitle,
      messageBuilder: (ctx, state) => ctx.l10n.entryCodeDialogMessage(
        state.pendingEntryCodeCourse?.courseName ?? '',
      ),
      labelBuilder: (ctx) => ctx.l10n.joinCodeLabel,
      hintBuilder: (ctx) => ctx.l10n.joinByCodeHint,
      textStyleBuilder: (ctx) => Theme.of(ctx).textTheme.bodyLarge?.copyWith(
        fontFamily: 'JetBrainsMono',
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
      errorTextBuilder: (state) => state.entryCodeError,
      isLoadingBuilder: (state) => state.isSubmittingEntryCode,
      validator: (ctx, value) {
        final l10n = ctx.l10n;
        final trimmed = value.trim();
        if (trimmed.isEmpty) return l10n.validationJoinCodeRequired;
        if (trimmed.length > CourseUiHelper.maxGeneratedCodeLength) {
          return l10n.validationJoinCodeMax;
        }
        return null;
      },
      onSubmit: (value) => bloc.add(JoinEntryCodeSubmitted(value)),
      onDismiss: () => bloc.add(const JoinEntryCodePromptDismissed()),
    ),
  );
  if (bloc.state.pendingEntryCodeCourse != null) {
    bloc.add(const JoinEntryCodePromptDismissed());
  }
}

class _SingleFieldPromptDialog extends StatefulWidget {
  final JoinCourseBloc bloc;
  final Key fieldKey;
  final IconData icon;
  final bool Function(JoinCourseState prev, JoinCourseState curr) shouldAutoPop;
  final String Function(BuildContext context, JoinCourseState state)
  titleBuilder;
  final String Function(BuildContext context, JoinCourseState state)
  messageBuilder;
  final String Function(BuildContext context) labelBuilder;
  final String Function(BuildContext context) hintBuilder;
  final TextStyle? Function(BuildContext context)? textStyleBuilder;
  final String? Function(JoinCourseState state) errorTextBuilder;
  final bool Function(JoinCourseState state) isLoadingBuilder;
  final String? Function(BuildContext context, String value) validator;
  final ValueChanged<String> onSubmit;
  final VoidCallback onDismiss;

  const _SingleFieldPromptDialog({
    required this.bloc,
    required this.fieldKey,
    required this.icon,
    required this.shouldAutoPop,
    required this.titleBuilder,
    required this.messageBuilder,
    required this.labelBuilder,
    required this.hintBuilder,
    this.textStyleBuilder,
    required this.errorTextBuilder,
    required this.isLoadingBuilder,
    required this.validator,
    required this.onSubmit,
    required this.onDismiss,
  });

  @override
  State<_SingleFieldPromptDialog> createState() =>
      _SingleFieldPromptDialogState();
}

class _SingleFieldPromptDialogState extends State<_SingleFieldPromptDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onSubmit(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinCourseBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<JoinCourseBloc, JoinCourseState>(
        listenWhen: widget.shouldAutoPop,
        listener: (ctx, _) {
          Navigator.of(ctx, rootNavigator: true).pop();
        },
        builder: (ctx, state) {
          final l10n = ctx.l10n;
          return AppDialog<void>(
            title: widget.titleBuilder(ctx, state),
            message: widget.messageBuilder(ctx, state),
            icon: widget.icon,
            content: Form(
              key: _formKey,
              child: AppTextField(
                key: widget.fieldKey,
                controller: _controller,
                label: widget.labelBuilder(ctx),
                hintText: widget.hintBuilder(ctx),
                autofocus: true,
                textInputAction: TextInputAction.done,
                textStyle: widget.textStyleBuilder?.call(ctx),
                errorText: widget.errorTextBuilder(state),
                validator: (val) => widget.validator(ctx, val ?? ''),
                onSubmitted: (_) => _submit(),
              ),
            ),
            actions: [
              AppDialogAction<void>.cancel(
                label: l10n.cancel,
                onPressed: widget.onDismiss,
              ),
              AppDialogAction<void>.primary(
                label: l10n.joinButtonAction,
                isLoading: widget.isLoadingBuilder(state),
                autoPop: false,
                onPressed: _submit,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Centered Waitlist Confirmation dialog shown after joining a waitlist course.
Future<void> showWaitlistConfirmationDialog(
  BuildContext context, {
  required String courseName,
}) {
  final l10n = context.l10n;
  return AppDialog.show<void>(
    context,
    title: l10n.waitlistDialogTitle,
    message: l10n.waitlistDialogMessage(courseName),
    icon: AppIcons.waitlist,
    iconColor: Colors.white,
    iconBackgroundColor: AppColors.warning,
    solidIconBackground: true,
    actions: [AppDialogAction<void>.primary(label: l10n.gotItAction)],
  );
}
