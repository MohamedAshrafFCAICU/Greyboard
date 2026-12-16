import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/app_sub_tab_bar.dart';
import '../bloc/course_grades_state.dart';

enum GradesOverflowAction { exportExcel, reorderItems }

/// Compact Instructor Gradebook header with `By Student | By Item` switcher,
/// overflow export/reorder actions, and student search input.
class GradesInstructorControlsRow extends StatefulWidget {
  final GradesViewMode viewMode;
  final int studentCount;
  final int itemCount;
  final String searchQuery;
  final bool canManage;
  final bool isExporting;
  final ValueChanged<GradesViewMode> onViewModeChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onExportExcel;
  final VoidCallback onReorderItems;

  const GradesInstructorControlsRow({
    super.key,
    required this.viewMode,
    required this.studentCount,
    required this.itemCount,
    required this.searchQuery,
    required this.canManage,
    required this.isExporting,
    required this.onViewModeChanged,
    required this.onSearchChanged,
    required this.onExportExcel,
    required this.onReorderItems,
  });

  @override
  State<GradesInstructorControlsRow> createState() =>
      _GradesInstructorControlsRowState();
}

class _GradesInstructorControlsRowState
    extends State<GradesInstructorControlsRow> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant GradesInstructorControlsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchController.text &&
        widget.searchQuery.isEmpty) {
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showReorder = widget.canManage && widget.itemCount > 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AppSubTabBar<GradesViewMode>(
                activeValue: widget.viewMode,
                onChanged: widget.onViewModeChanged,
                items: [
                  AppSubTabItem<GradesViewMode>(
                    buttonKey: const Key('grades_subtab_by_student'),
                    value: GradesViewMode.byStudent,
                    label: l10n.gradesViewByStudent,
                    icon: AppIcons.students,
                    count: widget.studentCount,
                  ),
                  AppSubTabItem<GradesViewMode>(
                    buttonKey: const Key('grades_subtab_by_item'),
                    value: GradesViewMode.byItem,
                    label: l10n.gradesViewByItem,
                    icon: AppIcons.grades,
                    count: widget.itemCount,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IgnorePointer(
              ignoring: widget.isExporting,
              child: AnimatedOpacity(
                opacity: widget.isExporting ? 0.55 : 1.0,
                duration: const Duration(milliseconds: 180),
                child: AppPopupMenu<GradesOverflowAction>(
                  key: const Key('grades_overflow_menu'),
                  tooltip: l10n.courseTabGrades,
                  showTriggerBackground: false,
                  items: [
                    AppPopupMenuItem<GradesOverflowAction>(
                      itemKey: const Key('grades_menu_export'),
                      value: GradesOverflowAction.exportExcel,
                      label: l10n.gradesExportExcelAction,
                      icon: AppIcons.downloadFile,
                    ),
                    if (showReorder)
                      AppPopupMenuItem<GradesOverflowAction>(
                        itemKey: const Key('grades_menu_reorder'),
                        value: GradesOverflowAction.reorderItems,
                        label: l10n.gradesReorderAction,
                        icon: AppIcons.reorder,
                      ),
                  ],
                  onSelected: (action) {
                    switch (action) {
                      case GradesOverflowAction.exportExcel:
                        widget.onExportExcel();
                      case GradesOverflowAction.reorderItems:
                        widget.onReorderItems();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: ClipRect(
            child: widget.viewMode == GradesViewMode.byStudent
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: AppSearchBar(
                      key: const Key('grades_student_search_bar'),
                      controller: _searchController,
                      hintText: l10n.gradesSearchHint,
                      debounceDuration: const Duration(milliseconds: 180),
                      minLength: 1,
                      minHeight: 44.0,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 10.0,
                      ),
                      onSearch: widget.onSearchChanged,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
