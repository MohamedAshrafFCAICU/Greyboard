import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../domain/entities/course_gradebook.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../utils/grades_ui_helper.dart';

/// Modal bottom sheet to reorder gradebook columns with drag-and-drop or
/// accessible move up/down buttons.
class GradeReorderSheet extends StatefulWidget {
  final CourseGradesBloc bloc;
  final String courseId;
  final List<GradeItem> initialItems;

  const GradeReorderSheet({
    super.key,
    required this.bloc,
    required this.courseId,
    required this.initialItems,
  });

  static Future<void> showAndReorder(
    BuildContext context, {
    required CourseGradesBloc bloc,
    required String courseId,
    required List<GradeItem> items,
  }) async {
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.gradesReorderSheetTitle,
      child: BlocProvider<CourseGradesBloc>.value(
        value: bloc,
        child: GradeReorderSheet(
          bloc: bloc,
          courseId: courseId,
          initialItems: items,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, context.l10n.gradesReorderedToast);
      if (!bloc.isClosed) {
        bloc.add(const CourseGradesFeedbackCleared());
      }
    }
  }

  @override
  State<GradeReorderSheet> createState() => _GradeReorderSheetState();
}

class _GradeReorderSheetState extends State<GradeReorderSheet> {
  late List<GradeItem> _ordered;
  DateTime? _initialSuccessTs;

  @override
  void initState() {
    super.initState();
    _initialSuccessTs = widget.bloc.state.submitSuccessTimestamp;
    _ordered = List<GradeItem>.of(widget.initialItems);
  }

  bool get _hasChanges {
    if (_ordered.length != widget.initialItems.length) return false;
    for (var i = 0; i < _ordered.length; i++) {
      if (_ordered[i].gradeItemId != widget.initialItems[i].gradeItemId) {
        return true;
      }
    }
    return false;
  }

  void _moveItem(int oldIndex, int newIndex) {
    setState(() {
      final item = _ordered.removeAt(oldIndex);
      _ordered.insert(newIndex, item);
    });
  }

  void _moveStep(int index, int delta) {
    final nextIndex = index + delta;
    if (nextIndex < 0 || nextIndex >= _ordered.length) return;
    setState(() {
      final item = _ordered.removeAt(index);
      _ordered.insert(nextIndex, item);
    });
  }

  void _submit() {
    if (!_hasChanges || widget.bloc.isClosed) return;
    widget.bloc.add(
      CourseGradesReorderRequested(
        ReorderGradeItemsInput(
          courseId: widget.courseId,
          items: [
            for (var i = 0; i < _ordered.length; i++)
              GradeItemOrderInput(
                gradeItemId: _ordered[i].gradeItemId,
                orderIndex: i,
              ),
          ],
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
        final canSubmit = !state.isSubmitting && _hasChanges;
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            bottomPad,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.gradesReorderHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemCount: _ordered.length,
                  onReorderItem: state.isSubmitting ? (_, _) {} : _moveItem,
                  itemBuilder: (context, index) {
                    final item = _ordered[index];
                    return Padding(
                      key: ValueKey<String>(item.gradeItemId),
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                      child: AppContentCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Row(
                          children: [
                            ReorderableDragStartListener(
                              index: index,
                              child: Icon(
                                AppIcons.dragHandle,
                                size: 20,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              GradesUiHelper.iconForType(item.type),
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    l10n.gradesPointsSuffix(
                                      GradesUiHelper.formatNumber(
                                        item.totalPoints,
                                      ),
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
                            ),
                            IconButton(
                              key: Key('grades_move_up_${item.gradeItemId}'),
                              icon: const Icon(AppIcons.moveUp, size: 18),
                              visualDensity: VisualDensity.compact,
                              onPressed: index > 0 && !state.isSubmitting
                                  ? () => _moveStep(index, -1)
                                  : null,
                            ),
                            IconButton(
                              key: Key('grades_move_down_${item.gradeItemId}'),
                              icon: const Icon(AppIcons.moveDown, size: 18),
                              visualDensity: VisualDensity.compact,
                              onPressed:
                                  index < _ordered.length - 1 &&
                                      !state.isSubmitting
                                  ? () => _moveStep(index, 1)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppActionButton(
                key: const Key('grade_reorder_submit'),
                label: l10n.gradesSaveOrderAction,
                icon: AppIcons.check,
                isFullWidth: true,
                isLoading: state.isSubmitting,
                onPressed: canSubmit ? _submit : null,
              ),
            ],
          ),
        );
      },
    );
  }
}
