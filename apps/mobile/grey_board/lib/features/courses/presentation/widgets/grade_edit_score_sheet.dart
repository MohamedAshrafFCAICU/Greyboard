import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../domain/entities/course_gradebook.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../utils/grades_ui_helper.dart';

/// Modal bottom sheet to assign or update a single student's grade item score.
class GradeEditScoreSheet extends StatefulWidget {
  final CourseGradesBloc bloc;
  final String courseId;
  final GradeItem item;
  final StudentGradeRow student;
  final double? currentScore;

  const GradeEditScoreSheet({
    super.key,
    required this.bloc,
    required this.courseId,
    required this.item,
    required this.student,
    required this.currentScore,
  });

  /// Shows the score editor and pops `true` on save so the caller can show a
  /// root-navigator toast after the sheet closes.
  static Future<void> showAndEdit(
    BuildContext context, {
    required CourseGradesBloc bloc,
    required String courseId,
    required GradeItem item,
    required StudentGradeRow student,
    required double? currentScore,
  }) async {
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.gradesEditScoreSheetTitle,
      child: BlocProvider<CourseGradesBloc>.value(
        value: bloc,
        child: GradeEditScoreSheet(
          bloc: bloc,
          courseId: courseId,
          item: item,
          student: student,
          currentScore: currentScore,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, context.l10n.gradesScoreSavedToast);
      if (!bloc.isClosed) {
        bloc.add(const CourseGradesFeedbackCleared());
      }
    }
  }

  @override
  State<GradeEditScoreSheet> createState() => _GradeEditScoreSheetState();
}

class _GradeEditScoreSheetState extends State<GradeEditScoreSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  DateTime? _initialSuccessTs;

  @override
  void initState() {
    super.initState();
    _initialSuccessTs = widget.bloc.state.submitSuccessTimestamp;
    _controller = TextEditingController(
      text: widget.currentScore != null
          ? GradesUiHelper.formatNumber(widget.currentScore!)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _parsedScore =>
      ArabicNumberUtils.tryParseDouble(_controller.text);

  bool get _isValidScore {
    final parsed = _parsedScore;
    if (parsed == null) return false;
    return parsed >= 0 && parsed <= widget.item.totalPoints;
  }

  bool get _isUnchanged {
    final parsed = _parsedScore;
    if (parsed == null || widget.currentScore == null) return false;
    return (parsed - widget.currentScore!).abs() < 0.001;
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = _parsedScore;
    if (parsed == null || widget.bloc.isClosed) return;
    widget.bloc.add(
      CourseGradesAssignScoreRequested(
        AssignStudentGradeInput(
          courseId: widget.courseId,
          gradeItemId: widget.item.gradeItemId,
          studentUserId: widget.student.studentUserId,
          score: parsed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bottomPad = AppLayout.bottomSheetClearance(context);
    final maxLabel = GradesUiHelper.formatNumber(widget.item.totalPoints);

    return BlocConsumer<CourseGradesBloc, CourseGradesState>(
      bloc: widget.bloc,
      listenWhen: (prev, curr) =>
          prev.submitSuccessTimestamp != curr.submitSuccessTimestamp ||
          prev.actionTimestamp != curr.actionTimestamp,
      listener: (context, state) {
        if (state.submitSuccessTimestamp != null &&
            state.submitSuccessTimestamp != _initialSuccessTs &&
            state.actionError == null) {
          Navigator.of(context).pop(true);
          return;
        }
        if (state.actionError != null && state.actionError!.isNotEmpty) {
          SnackBarUtils.showError(
            context,
            GradesUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            ),
          );
          if (!widget.bloc.isClosed) {
            widget.bloc.add(const CourseGradesFeedbackCleared());
          }
        }
      },
      builder: (context, state) {
        final canSubmit = !state.isSubmitting && _isValidScore && !_isUnchanged;
        return SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            bottomPad,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.student.fullName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.item.name,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppNumberField(
                  key: const Key('grade_edit_score_field'),
                  controller: _controller,
                  label: l10n.gradesScoreFieldLabel(maxLabel),
                  min: 0,
                  max: widget.item.totalPoints,
                  allowDecimal: true,
                  maxDecimalPlaces: 2,
                  autofocus: true,
                  enabled: !state.isSubmitting,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) {
                    if (canSubmit) _submit();
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppActionButton(
                  key: const Key('grade_edit_score_submit'),
                  label: l10n.gradesSaveScoreAction,
                  icon: AppIcons.check,
                  isFullWidth: true,
                  isLoading: state.isSubmitting,
                  onPressed: canSubmit ? _submit : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
