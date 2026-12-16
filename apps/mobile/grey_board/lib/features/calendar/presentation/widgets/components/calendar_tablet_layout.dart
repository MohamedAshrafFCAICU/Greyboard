import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_content_card.dart';
import '../../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../../core/widgets/calendar/app_calendar_grid.dart';
import '../../../../../core/widgets/calendar/app_calendar_header.dart';
import '../../../domain/entities/calendar_filter.dart';
import '../calendar_filter_bar.dart';

/// Tablet (`600–1023px`) Global Calendar layout with pull-to-refresh, centered
/// full-viewport calendar grid, and bottom shell clearance.
class CalendarTabletLayout extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final bool startOnSaturday;
  final CalendarSourceFilter sourceFilter;
  final String? selectedCourseId;
  final List<CalendarCourseOption> courseOptions;
  final Map<DateTime, List<CalendarGridMarker>> markersByDay;
  final Future<void> Function() onRefresh;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;
  final VoidCallback onTodayPressed;
  final VoidCallback onToggleWeekStart;
  final ValueChanged<CalendarSourceFilter> onSourceFilterChanged;
  final ValueChanged<String?> onCourseFilterSelected;
  final VoidCallback onAddPersonalEvent;

  const CalendarTabletLayout({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.startOnSaturday,
    required this.sourceFilter,
    required this.selectedCourseId,
    required this.courseOptions,
    required this.markersByDay,
    required this.onRefresh,
    required this.onMonthChanged,
    required this.onDaySelected,
    required this.onTodayPressed,
    required this.onToggleWeekStart,
    required this.onSourceFilterChanged,
    required this.onCourseFilterSelected,
    required this.onAddPersonalEvent,
  });

  @override
  Widget build(BuildContext context) {
    final bottomClearance = AppLayout.bottomShellClearance(context);

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final targetHeight = math.max(constraints.maxHeight, 620.0);
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: targetHeight,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      bottomClearance,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CalendarFilterBar(
                          sourceFilter: sourceFilter,
                          selectedCourseId: selectedCourseId,
                          courseOptions: courseOptions,
                          onSourceFilterChanged: onSourceFilterChanged,
                          onCourseFilterSelected: onCourseFilterSelected,
                          onAddPersonalEvent: onAddPersonalEvent,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Expanded(
                          child: AppContentCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppCalendarHeader(
                                  focusedMonth: focusedMonth,
                                  startOnSaturday: startOnSaturday,
                                  onMonthSelected: onMonthChanged,
                                  onTodayPressed: onTodayPressed,
                                  onToggleWeekStart: onToggleWeekStart,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Expanded(
                                  child: AppCalendarGrid(
                                    focusedMonth: focusedMonth,
                                    selectedDate: selectedDate,
                                    markersByDay: markersByDay,
                                    startOnSaturday: startOnSaturday,
                                    expandToFill: true,
                                    onMonthChanged: onMonthChanged,
                                    onDaySelected: onDaySelected,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
