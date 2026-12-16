import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../utils/calendar_grid_helper.dart';
import 'app_calendar_day_cell.dart';

/// Lightweight marker descriptor rendered inside [AppCalendarGrid] day cells.
class CalendarGridMarker {
  final String id;
  final String title;
  final String? colorHex;

  const CalendarGridMarker({
    required this.id,
    required this.title,
    this.colorHex,
  });
}

/// Zero-dependency pure-Flutter port of GraphSphere's Samsung-style month grid.
///
/// Features horizontal `PageView` month swiping, up to 2 inline colored event
/// pill bars + `+N` overflow badge per cell, subtle `hasEvents` tint, `Today`
/// ring, and Greyboard's elevated monochrome selection cell styling.
class AppCalendarGrid extends StatefulWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final Map<DateTime, List<CalendarGridMarker>> markersByDay;
  final bool startOnSaturday;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onMonthChanged;
  final bool expandToFill;

  const AppCalendarGrid({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.markersByDay,
    required this.onDaySelected,
    required this.onMonthChanged,
    this.startOnSaturday = false,
    this.expandToFill = false,
  });

  @override
  State<AppCalendarGrid> createState() => _AppCalendarGridState();
}

class _AppCalendarGridState extends State<AppCalendarGrid> {
  static const int _baseYear = CalendarGridHelper.minCalendarYear;
  static const int _maxYear = CalendarGridHelper.maxCalendarYear;
  static const int _totalPages = (_maxYear - _baseYear + 1) * 12; // 2020..2035
  static const double _weekdayHeaderHeight = 28.0;
  static const double _boundedRowHeight = 62.0;

  late final PageController _pageController;
  int _lastReportedPage = -1;
  bool _suppressPageCallback = false;

  int _pageForMonth(DateTime month) {
    final idx = (month.year - _baseYear) * 12 + (month.month - 1);
    return idx.clamp(0, _totalPages - 1);
  }

  DateTime _monthForPage(int page) {
    final clamped = page.clamp(0, _totalPages - 1);
    final year = _baseYear + (clamped ~/ 12);
    final month = (clamped % 12) + 1;
    return DateTime(year, month, 1);
  }

  @override
  void initState() {
    super.initState();
    final initialPage = _pageForMonth(widget.focusedMonth);
    _lastReportedPage = initialPage;
    _pageController = PageController(initialPage: initialPage, keepPage: false);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncAttachedPage());
  }

  void _syncAttachedPage() {
    if (!mounted || !_pageController.hasClients) return;
    final desired = _pageForMonth(widget.focusedMonth);
    final current = _pageController.page?.round();
    if (current != null && current != desired) {
      _suppressPageCallback = true;
      _lastReportedPage = desired;
      _pageController.jumpToPage(desired);
      _suppressPageCallback = false;
    }
  }

  @override
  void didUpdateWidget(covariant AppCalendarGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetPage = _pageForMonth(widget.focusedMonth);
    if (targetPage != _lastReportedPage) {
      _lastReportedPage = targetPage;
      if (_pageController.hasClients) {
        _suppressPageCallback = true;
        _pageController
            .animateToPage(
              targetPage,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() {
              _suppressPageCallback = false;
            });
      } else {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _syncAttachedPage(),
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pager = PageView.builder(
      controller: _pageController,
      itemCount: _totalPages,
      onPageChanged: (page) {
        if (_suppressPageCallback) {
          _lastReportedPage = page;
          return;
        }
        if (!_pageController.hasClients ||
            !_pageController.position.hasViewportDimension) {
          return;
        }
        if (page == _lastReportedPage) return;
        _lastReportedPage = page;
        widget.onMonthChanged(_monthForPage(page));
      },
      itemBuilder: (context, page) {
        final monthDate = _monthForPage(page);
        return _MonthPage(
          monthDate: monthDate,
          selectedDate: widget.selectedDate,
          markersByDay: widget.markersByDay,
          startOnSaturday: widget.startOnSaturday,
          onDaySelected: widget.onDaySelected,
          expandToFill: widget.expandToFill,
        );
      },
    );

    return Column(
      mainAxisSize: widget.expandToFill ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WeekdayHeaderRow(
          startOnSaturday: widget.startOnSaturday,
          height: _weekdayHeaderHeight,
        ),
        const SizedBox(height: 4),
        if (widget.expandToFill)
          Expanded(child: pager)
        else
          SizedBox(
            height: _boundedRowHeight * CalendarGridHelper.maxGridWeeks,
            child: pager,
          ),
      ],
    );
  }
}

class _WeekdayHeaderRow extends StatelessWidget {
  final bool startOnSaturday;
  final double height;

  const _WeekdayHeaderRow({
    required this.startOnSaturday,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final samples = CalendarGridHelper.weekdayHeaderSamples(
      startOnSaturday: startOnSaturday,
    );

    return SizedBox(
      height: height,
      child: Row(
        children: samples
            .map((day) {
              final isWeekend = CalendarGridHelper.isWeekend(day);
              final label = DateFormat.E(locale).format(day);
              return Expanded(
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isWeekend
                          ? theme.colorScheme.error.withValues(alpha: 0.78)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}

class _MonthPage extends StatelessWidget {
  final DateTime monthDate;
  final DateTime selectedDate;
  final Map<DateTime, List<CalendarGridMarker>> markersByDay;
  final bool startOnSaturday;
  final ValueChanged<DateTime> onDaySelected;
  final bool expandToFill;

  const _MonthPage({
    required this.monthDate,
    required this.selectedDate,
    required this.markersByDay,
    required this.startOnSaturday,
    required this.onDaySelected,
    required this.expandToFill,
  });

  @override
  Widget build(BuildContext context) {
    final days = CalendarGridHelper.buildMonthGridDays(
      monthDate.year,
      monthDate.month,
      startOnSaturday: startOnSaturday,
    );
    final today = CalendarGridHelper.localDateKey(DateTime.now());

    return Column(
      children: List.generate(CalendarGridHelper.maxGridWeeks, (weekIdx) {
        final start = weekIdx * CalendarGridHelper.daysPerWeek;
        final rowDays = days.sublist(
          start,
          start + CalendarGridHelper.daysPerWeek,
        );
        return Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowDays
                .map((day) {
                  final key = DateTime(day.year, day.month, day.day);
                  final isCurrentMonth = day.month == monthDate.month;
                  final isToday = CalendarGridHelper.isSameLocalDay(day, today);
                  final isSelected = CalendarGridHelper.isSameLocalDay(
                    day,
                    selectedDate,
                  );
                  final markers =
                      markersByDay[key] ?? const <CalendarGridMarker>[];
                  return Expanded(
                    child: AppCalendarDayCell(
                      day: day,
                      isCurrentMonth: isCurrentMonth,
                      isToday: isToday,
                      isSelected: isSelected,
                      markers: markers,
                      onTap: () => onDaySelected(day),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        );
      }),
    );
  }
}
