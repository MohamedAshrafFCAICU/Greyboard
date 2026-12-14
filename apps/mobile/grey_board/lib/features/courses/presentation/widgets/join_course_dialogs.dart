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
    pageBuilder: (dialogCtx, _, _) => _StudentIdPromptDialog(bloc: bloc),
  );
  if (bloc.state.pendingStudentIdInput != null) {
    bloc.add(const JoinStudentIdPromptDismissed());
  }
}

class _StudentIdPromptDialog extends StatefulWidget {
  final JoinCourseBloc bloc;

  const _StudentIdPromptDialog({required this.bloc});

  @override
  State<_StudentIdPromptDialog> createState() => _StudentIdPromptDialogState();
}

class _StudentIdPromptDialogState extends State<_StudentIdPromptDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.bloc.add(JoinStudentIdSubmitted(_controller.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinCourseBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<JoinCourseBloc, JoinCourseState>(
        listenWhen: (prev, curr) =>
            prev.pendingStudentIdInput != null &&
            curr.pendingStudentIdInput == null,
        listener: (ctx, _) {
          Navigator.of(ctx, rootNavigator: true).pop();
        },
        builder: (ctx, state) {
          final l10n = ctx.l10n;
          return AppDialog<void>(
            title: l10n.studentIdDialogTitle,
            message: l10n.studentIdDialogMessage,
            icon: AppIcons.badge,
            content: Form(
              key: _formKey,
              child: AppTextField(
                key: const Key('join_student_id_field'),
                controller: _controller,
                label: l10n.studentIdLabel,
                hintText: l10n.studentIdHint,
                autofocus: true,
                textInputAction: TextInputAction.done,
                errorText: state.studentIdError,
                validator: (val) {
                  final trimmed = (val ?? '').trim();
                  if (trimmed.isEmpty) {
                    return l10n.validationStudentIdRequired;
                  }
                  if (trimmed.length > CourseUiHelper.maxStudentIdLength) {
                    return l10n.validationStudentIdRequired;
                  }
                  return null;
                },
                onSubmitted: (_) => _submit(),
              ),
            ),
            actions: [
              AppDialogAction<void>.cancel(
                label: l10n.cancel,
                onPressed: () {
                  widget.bloc.add(const JoinStudentIdPromptDismissed());
                },
              ),
              AppDialogAction<void>.primary(
                label: l10n.joinButtonAction,
                isLoading: state.isSubmittingStudentId,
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
    pageBuilder: (dialogCtx, _, _) => _EntryCodePromptDialog(bloc: bloc),
  );
  if (bloc.state.pendingEntryCodeCourse != null) {
    bloc.add(const JoinEntryCodePromptDismissed());
  }
}

class _EntryCodePromptDialog extends StatefulWidget {
  final JoinCourseBloc bloc;

  const _EntryCodePromptDialog({required this.bloc});

  @override
  State<_EntryCodePromptDialog> createState() => _EntryCodePromptDialogState();
}

class _EntryCodePromptDialogState extends State<_EntryCodePromptDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.bloc.add(JoinEntryCodeSubmitted(_controller.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinCourseBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<JoinCourseBloc, JoinCourseState>(
        listenWhen: (prev, curr) =>
            prev.pendingEntryCodeCourse != null &&
            curr.pendingEntryCodeCourse == null,
        listener: (ctx, _) {
          Navigator.of(ctx, rootNavigator: true).pop();
        },
        builder: (ctx, state) {
          final l10n = ctx.l10n;
          final courseName = state.pendingEntryCodeCourse?.courseName ?? '';
          return AppDialog<void>(
            title: l10n.entryCodeDialogTitle,
            message: l10n.entryCodeDialogMessage(courseName),
            icon: AppIcons.key,
            content: Form(
              key: _formKey,
              child: AppTextField(
                key: const Key('join_entry_code_field'),
                controller: _controller,
                label: l10n.joinCodeLabel,
                hintText: l10n.joinByCodeHint,
                autofocus: true,
                textInputAction: TextInputAction.done,
                textStyle: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                  fontFamily: 'JetBrainsMono',
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
                errorText: state.entryCodeError,
                validator: (val) {
                  final trimmed = (val ?? '').trim();
                  if (trimmed.isEmpty) {
                    return l10n.validationJoinCodeRequired;
                  }
                  if (trimmed.length > CourseUiHelper.maxGeneratedCodeLength) {
                    return l10n.validationJoinCodeMax;
                  }
                  return null;
                },
                onSubmitted: (_) => _submit(),
              ),
            ),
            actions: [
              AppDialogAction<void>.cancel(
                label: l10n.cancel,
                onPressed: () {
                  widget.bloc.add(const JoinEntryCodePromptDismissed());
                },
              ),
              AppDialogAction<void>.primary(
                label: l10n.joinButtonAction,
                isLoading: state.isSubmittingEntryCode,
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
