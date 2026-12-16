import 'package:material_ui/material_ui.dart';

import '../../../../../core/l10n/l10n_extension.dart';
import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/calendar_grid_helper.dart';
import '../../../../../core/widgets/app_content_card.dart';
import '../../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../../core/widgets/calendar/app_calendar_grid.dart';
import '../../../../../core/widgets/calendar/app_calendar_header.dart';
import '../../../../../core/widgets/empty_state_indicator.dart';
import '../../../domain/entities/calendar_event.dart';
import '../../../domain/entities/calendar_filter.dart';
import '../calendar_filter_bar.dart';

/// Desktop (`>= 1024px`) Global Calendar layout: `maxWidth: 1200`, `7:5` split
/// between the month grid on the left and the inline selected-day agenda on
/// the right.
class CalendarDesktopLayout extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final bool startOnSaturday;
  final CalendarSourceFilter sourceFilter;
  final String? selectedCourseId;
  final List<CalendarCourseOption> courseOptions;
  final Map<DateTime, List<CalendarGridMarker>> markersByDay;
  final List<CalendarEvent> dayEvents;
  final Future<void> Function() onRefresh;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;
  final VoidCallback onTodayPressed;
  final VoidCallback onToggleWeekStart;
  final ValueChanged<CalendarSourceFilter> onSourceFilterChanged;
  final ValueChanged<String?> onCourseFilterSelected;
  final VoidCallback onAddPersonalEvent;
  final Widget Function(CalendarEvent event) eventCardBuilder;

  const CalendarDesktopLayout({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.startOnSaturday,
    required this.sourceFilter,
    required this.selectedCourseId,
    required this.courseOptions,
    required this.markersByDay,
    required this.dayEvents,
    required this.onRefresh,
    required this.onMonthChanged,
    required this.onDaySelected,
    required this.onTodayPressed,
    required this.onToggleWeekStart,
    required this.onSourceFilterChanged,
    required this.onCourseFilterSelected,
    required this.onAddPersonalEvent,
    required this.eventCardBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateHeader = CalendarGridHelper.formatDateHeader(
      selectedDate,
      todayLabel: l10n.calendarTodayAction,
      tomorrowLabel: l10n.calendarTomorrowLabel,
      yesterdayLabel: l10n.calendarYesterdayLabel,
      locale: locale,
    );

    final calendarCard = AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          AppCalendarGrid(
            focusedMonth: focusedMonth,
            selectedDate: selectedDate,
            markersByDay: markersByDay,
            startOnSaturday: startOnSaturday,
            onMonthChanged: onMonthChanged,
            onDaySelected: onDaySelected,
          ),
        ],
      ),
    );

    final agendaPane = AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateHeader,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                l10n.calendarEventsCount(dayEvents.length),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (dayEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: EmptyStateIndicator(
                icon: AppIcons.eventNote,
                title: l10n.calendarNoEventsDayTitle,
                message: l10n.calendarEmptyGlobalSubtitle,
                actionText: l10n.calendarAddEventAction,
                onAction: onAddPersonalEvent,
              ),
            )
          else
            ...List.generate(
              dayEvents.length,
              (i) => Padding(
                padding: EdgeInsets.only(
                  bottom: i == dayEvents.length - 1 ? 0 : AppSpacing.sm,
                ),
                child: eventCardBuilder(dayEvents[i]),
              ),
            ),
        ],
      ),
    );

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppLayout.bottomShellClearance(context),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: calendarCard),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(flex: 5, child: agendaPane),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
