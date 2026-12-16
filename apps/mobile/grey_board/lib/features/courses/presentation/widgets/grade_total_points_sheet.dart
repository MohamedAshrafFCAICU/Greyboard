import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../domain/entities/course_gradebook.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../utils/grades_ui_helper.dart';

/// Modal bottom sheet to update a grade item's total points with proportional
/// score rescaling notice.
class GradeTotalPointsSheet extends StatefulWidget {
  final CourseGradesBloc bloc;
  final String courseId;
  final GradeItem item;

  const GradeTotalPointsSheet({
    super.key,
    required this.bloc,
    required this.courseId,
    required this.item,
  });

  static Future<void> showAndEdit(
    BuildContext context, {
    required CourseGradesBloc bloc,
    required String courseId,
    required GradeItem item,
  }) async {
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.gradesEditTotalPointsAction,
      child: BlocProvider<CourseGradesBloc>.value(
        value: bloc,
        child: GradeTotalPointsSheet(
          bloc: bloc,
          courseId: courseId,
          item: item,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.gradesTotalPointsUpdatedToast,
      );
      if (!bloc.isClosed) {
        bloc.add(const CourseGradesFeedbackCleared());
      }
    }
  }

  @override
  State<GradeTotalPointsSheet> createState() => _GradeTotalPointsSheetState();
}

class _GradeTotalPointsSheetState extends State<GradeTotalPointsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  DateTime? _initialSuccessTs;

  @override
  void initState() {
    super.initState();
    _initialSuccessTs = widget.bloc.state.submitSuccessTimestamp;
    _controller = TextEditingController(
      text: GradesUiHelper.formatNumber(widget.item.totalPoints),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _parsedPoints =>
      ArabicNumberUtils.tryParseDouble(_controller.text);

  bool get _isValidPoints {
    final parsed = _parsedPoints;
    return parsed != null && parsed > 0;
  }

  bool get _isUnchanged {
    final parsed = _parsedPoints;
    if (parsed == null) return false;
    return (parsed - widget.item.totalPoints).abs() < 0.001;
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = _parsedPoints;
    if (parsed == null || widget.bloc.isClosed) return;
    widget.bloc.add(
      CourseGradesUpdateTotalPointsRequested(
        UpdateGradeItemTotalPointsInput(
          courseId: widget.courseId,
          gradeItemId: widget.item.gradeItemId,
          totalPoints: parsed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bottomPad = AppLayout.bottomSheetClearance(context);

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
        final canSubmit =
            !state.isSubmitting && _isValidPoints && !_isUnchanged;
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
                  widget.item.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppNumberField(
                  key: const Key('grade_total_points_field'),
                  controller: _controller,
                  label: l10n.gradesTotalPointsFieldLabel,
                  min: 0,
                  exclusiveMin: true,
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
                const SizedBox(height: AppSpacing.sm),
                AppContentCard(
                  padding: const EdgeInsets.all(AppSpacing.sm + 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        AppIcons.statusInfo,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.gradesTotalPointsRescaleNote,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppActionButton(
                  key: const Key('grade_total_points_submit'),
                  label: l10n.gradesSaveTotalPointsAction,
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
