import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/delete_course_options.dart';
import '../bloc/remove_course_cubit.dart';
import '../bloc/remove_course_state.dart';

class RemoveCourseSheetOutcome {
  final DeleteCourseResult? result;
  final bool accessRevoked;

  const RemoveCourseSheetOutcome({this.result, this.accessRevoked = false});
}

/// Creator-only modal bottom sheet for deleting an entire course and/or
/// selectively clearing course data sections (`DELETE /api/course/{id}`).
class RemoveCourseSheet extends StatefulWidget {
  final CourseDetail course;
  final RemoveCourseCubit? cubit;

  const RemoveCourseSheet({super.key, required this.course, this.cubit});

  static Future<RemoveCourseSheetOutcome?> show(
    BuildContext context, {
    required CourseDetail course,
    RemoveCourseCubit? cubit,
  }) {
    return AppEditorSheet.show<RemoveCourseSheetOutcome>(
      context: context,
      title: context.l10n.removeCourseSheetTitle,
      child: RemoveCourseSheet(course: course, cubit: cubit),
    );
  }

  @override
  State<RemoveCourseSheet> createState() => _RemoveCourseSheetState();
}

class _RemoveCourseSheetState extends State<RemoveCourseSheet> {
  late final RemoveCourseCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    if (widget.cubit != null) {
      _cubit = widget.cubit!;
      _ownsCubit = false;
    } else {
      _cubit = sl<RemoveCourseCubit>();
      _ownsCubit = true;
    }
  }

  @override
  void dispose() {
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  Future<void> _handleSubmit(RemoveCourseState state) async {
    if (!state.options.hasAnySelection) {
      await _cubit.submit(widget.course.courseId);
      return;
    }

    if (state.options.deleteCourse) {
      final l10n = context.l10n;
      final confirmed = await AppDialog.confirm(
        context,
        title: l10n.deleteCourseConfirmTitle,
        message: l10n.deleteCourseConfirmMessage(widget.course.courseName),
        confirmLabel: l10n.deleteCourseAction,
        cancelLabel: l10n.cancel,
        isDestructive: true,
        icon: AppIcons.trash,
      );
      if (!confirmed || !mounted) return;
    }

    await _cubit.submit(widget.course.courseId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocProvider<RemoveCourseCubit>.value(
      value: _cubit,
      child: BlocConsumer<RemoveCourseCubit, RemoveCourseState>(
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context)
                .pop(const RemoveCourseSheetOutcome(accessRevoked: true));
            return;
          }
          if (state.result != null) {
            Navigator.of(context)
                .pop(RemoveCourseSheetOutcome(result: state.result));
            return;
          }
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
          }
        },
        builder: (context, state) {
          final opts = state.options;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppContentCard(
                        borderColor: theme.colorScheme.error.withValues(
                          alpha: 0.35,
                        ),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              AppIcons.statusWarning,
                              size: 20,
                              color: theme.colorScheme.error,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.removeCourseWarning,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppContentCard(
                        padding: EdgeInsets.zero,
                        borderColor: opts.deleteCourse
                            ? theme.colorScheme.error
                            : null,
                        child: CheckboxListTile(
                          key: const Key('remove_entire_course_checkbox'),
                          value: opts.deleteCourse,
                          onChanged: state.isSubmitting
                              ? null
                              : (v) => _cubit.updateOptions(
                                  opts.copyWith(deleteCourse: v ?? false),
                                ),
                          activeColor: theme.colorScheme.error,
                          title: Text(
                            l10n.deleteEntireCourseLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            l10n.deleteEntireCourseSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.specificCourseDataLabel,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('remove_course_toggle_all_button'),
                            onPressed: state.isSubmitting
                                ? null
                                : _cubit.toggleAllDataSections,
                            child: Text(
                              opts.areAllDataSectionsSelected
                                  ? l10n.clearAllAction
                                  : l10n.selectAllAction,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AppContentCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_announcements_checkbox',
                              ),
                              title: l10n.removeSectionAnnouncements,
                              value: opts.deleteAnnouncements,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteAnnouncements: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_classwork_checkbox',
                              ),
                              title: l10n.removeSectionClasswork,
                              value: opts.deleteClasswork,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteClasswork: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_content_checkbox',
                              ),
                              title: l10n.removeSectionContent,
                              value: opts.deleteContent,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteContent: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_people_checkbox',
                              ),
                              title: l10n.removeSectionPeople,
                              value: opts.deletePeople,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deletePeople: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_calendar_checkbox',
                              ),
                              title: l10n.removeSectionCalendar,
                              value: opts.deleteCalendar,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteCalendar: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_grades_checkbox',
                              ),
                              title: l10n.removeSectionGrades,
                              value: opts.deleteGrades,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteGrades: v),
                              ),
                            ),
                            const Divider(height: 1),
                            _SectionCheckboxRow(
                              checkboxKey: const Key(
                                'remove_section_attendance_checkbox',
                              ),
                              title: l10n.removeSectionAttendance,
                              value: opts.deleteAttendance,
                              enabled: !state.isSubmitting,
                              onChanged: (v) => _cubit.updateOptions(
                                opts.copyWith(deleteAttendance: v),
                              ),
                            ),
                          ],
                        ),
                      ),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.showSelectionRequiredError) ...[
                      Text(
                        l10n.validationRemoveSelectionRequired,
                        key: const Key('remove_course_selection_error'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Row(
                      children: [
                        AppActionButton(
                          key: const Key('remove_course_cancel_button'),
                          label: l10n.cancel,
                          variant: AppButtonVariant.outline,
                          isFullWidth: false,
                          onPressed: state.isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppActionButton(
                            key: const Key('remove_course_submit_button'),
                            label: opts.deleteCourse
                                ? l10n.deleteCourseAction
                                : l10n.removeSelectedDataAction,
                            loadingLabel: l10n.removingCourseDataAction,
                            variant: AppButtonVariant.danger,
                            icon: AppIcons.trash,
                            isLoading: state.isSubmitting,
                            onPressed: state.isSubmitting
                                ? null
                                : () => _handleSubmit(state),
                          ),
                        ),
                      ],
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

class _SectionCheckboxRow extends StatelessWidget {
  final Key checkboxKey;
  final String title;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _SectionCheckboxRow({
    required this.checkboxKey,
    required this.title,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CheckboxListTile(
      key: checkboxKey,
      dense: true,
      value: value,
      onChanged: enabled ? (v) => onChanged(v ?? false) : null,
      activeColor: theme.colorScheme.error,
      title: Text(title, style: theme.textTheme.bodyMedium),
    );
  }
}
