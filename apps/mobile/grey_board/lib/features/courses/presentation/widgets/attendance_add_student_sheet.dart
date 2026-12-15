import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../utils/attendance_ui_helper.dart';
import 'attendance_sheet_parts.dart';

/// Modal bottom sheet to manually add a student by `studentIdInCourse`.
class AttendanceAddStudentSheet extends StatefulWidget {
  final String courseId;
  final String attendanceId;
  final String topicName;

  const AttendanceAddStudentSheet({
    super.key,
    required this.courseId,
    required this.attendanceId,
    required this.topicName,
  });

  static Future<bool?> show(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    required String attendanceId,
    required String topicName,
  }) {
    return AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.attendanceAddStudentSheetTitle,
      child: BlocProvider<CourseAttendanceBloc>.value(
        value: bloc,
        child: AttendanceAddStudentSheet(
          courseId: courseId,
          attendanceId: attendanceId,
          topicName: topicName,
        ),
      ),
    );
  }

  /// Opens [AttendanceAddStudentSheet] and displays the student-added toast
  /// once the modal sheet dismisses cleanly.
  static Future<void> showAndAdd(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    required String attendanceId,
    required String topicName,
  }) async {
    final succeeded = await show(
      context,
      bloc: bloc,
      courseId: courseId,
      attendanceId: attendanceId,
      topicName: topicName,
    );
    if (succeeded != true || !context.mounted) return;
    SnackBarUtils.showSuccess(
      context,
      context.l10n.attendanceStudentAddedToast,
    );
    bloc.add(const CourseAttendanceFeedbackCleared());
  }

  @override
  State<AttendanceAddStudentSheet> createState() =>
      _AttendanceAddStudentSheetState();
}

class _AttendanceAddStudentSheetState extends State<AttendanceAddStudentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _studentIdCtrl;
  bool _submitted = false;
  DateTime? _submitTimestamp;

  @override
  void initState() {
    super.initState();
    _studentIdCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _studentIdCtrl.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitted = true;
      _submitTimestamp = DateTime.now();
    });
    context.read<CourseAttendanceBloc>().add(
      CourseAttendanceAddStudentRequested(
        AddStudentAttendanceInput(
          courseId: widget.courseId,
          attendanceId: widget.attendanceId,
          studentIdInCourse: _studentIdCtrl.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocConsumer<CourseAttendanceBloc, CourseAttendanceState>(
      listenWhen: (prev, curr) =>
          _submitted &&
          prev.actionTimestamp != curr.actionTimestamp &&
          curr.lastMutation == CourseAttendanceMutationKind.studentAdded,
      listener: (context, state) {
        Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final showError =
            _submitted &&
            !state.isAddingStudent &&
            state.actionError != null &&
            state.actionTimestamp != null &&
            (_submitTimestamp == null ||
                !state.actionTimestamp!.isBefore(_submitTimestamp!));
        final errorText = showError
            ? AttendanceUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              )
            : null;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.topicName,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (errorText != null) ...[
                        AttendanceInlineErrorBanner(
                          key: const Key('attendance_add_student_error'),
                          message: errorText,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AppTextField(
                        key: const Key('attendance_add_student_id_field'),
                        controller: _studentIdCtrl,
                        label: l10n.attendanceStudentIdLabel,
                        hintText: l10n.attendanceStudentIdHint,
                        autofocus: true,
                        enabled: !state.isAddingStudent,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleSubmit(),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return l10n.attendanceValidationStudentIdRequired;
                          }
                          if (!AttendanceUiHelper.studentIdPattern.hasMatch(
                            trimmed,
                          )) {
                            return l10n.attendanceValidationStudentIdPattern;
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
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
              child: Row(
                children: [
                  AppActionButton(
                    label: l10n.cancel,
                    variant: AppButtonVariant.outline,
                    isFullWidth: false,
                    onPressed: state.isAddingStudent
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppActionButton(
                      key: const Key('attendance_add_student_submit'),
                      label: l10n.attendanceAddStudentAction,
                      loadingLabel: l10n.attendanceAddingStudentLabel,
                      icon: AppIcons.personAdd,
                      isLoading: state.isAddingStudent,
                      onPressed: state.isAddingStudent ? null : _handleSubmit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
