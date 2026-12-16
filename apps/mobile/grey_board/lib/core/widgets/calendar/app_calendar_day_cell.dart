import 'package:material_ui/material_ui.dart';

import '../../utils/calendar_grid_helper.dart';
import 'app_calendar_grid.dart';

/// Monochrome Samsung-style day cell rendered inside [AppCalendarGrid].
class AppCalendarDayCell extends StatelessWidget {
  final DateTime day;
  final bool isCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final List<CalendarGridMarker> markers;
  final VoidCallback onTap;

  const AppCalendarDayCell({
    super.key,
    required this.day,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.markers,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasEvents = markers.isNotEmpty;
    final isWeekend = CalendarGridHelper.isWeekend(day);

    final Color? bgColor;
    final BorderSide? borderSide;
    if (isSelected) {
      bgColor = Color.alphaBlend(
        theme.colorScheme.primary.withValues(alpha: 0.05),
        theme.colorScheme.surfaceContainerLowest,
      );
      borderSide = BorderSide(color: theme.colorScheme.primary, width: 1.5);
    } else if (isToday) {
      bgColor = theme.colorScheme.primary.withValues(alpha: 0.08);
      borderSide = BorderSide(
        color: theme.colorScheme.primary.withValues(alpha: 0.45),
        width: 1.0,
      );
    } else if (hasEvents && isCurrentMonth) {
      bgColor = theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.55);
      borderSide = null;
    } else {
      bgColor = null;
      borderSide = null;
    }

    final Color dayNumberColor;
    if (!isCurrentMonth) {
      dayNumberColor = theme.colorScheme.onSurfaceVariant.withValues(
        alpha: 0.35,
      );
    } else if (isSelected) {
      dayNumberColor = theme.colorScheme.primary;
    } else if (isWeekend && !isToday) {
      dayNumberColor = theme.colorScheme.error.withValues(alpha: 0.82);
    } else {
      dayNumberColor = theme.colorScheme.onSurface;
    }

    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: Material(
        color: bgColor ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
          side: borderSide ?? BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key(
            'calendar_day_${day.year}_${day.month.toString().padLeft(2, '0')}_${day.day.toString().padLeft(2, '0')}',
          ),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2.0, 2.0, 2.0, 2.0),
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context)
                      .scale(1.0)
                      .clamp(1.0, 1.2);
                  final availableHeight = constraints.maxHeight.isFinite
                      ? constraints.maxHeight
                      : 56.0;
                  final dayHeaderHeight = 14.5 * textScale;
                  final markerBudget = availableHeight - dayHeaderHeight - 2.0;

                  // Adapt pill count cleanly to tight / IME-shrunk heights so
                  // sub-pixel font rounding never overflows.
                  final int maxPillsToShow;
                  if (markerBudget >= 38.0 ||
                      (markerBudget >= 28.0 && markers.length <= 2)) {
                    maxPillsToShow = 2;
                  } else if (markerBudget >= 24.0 ||
                      (markerBudget >= 14.0 && markers.length <= 1)) {
                    maxPillsToShow = 1;
                  } else {
                    maxPillsToShow = 0;
                  }

                  final visibleMarkers = markers
                      .take(maxPillsToShow)
                      .toList(growable: false);
                  final remainingCount = markers.length - visibleMarkers.length;
                  final showOverflowBadge =
                      remainingCount > 0 &&
                      (maxPillsToShow == 2 ||
                          (maxPillsToShow == 1 && markerBudget >= 25.0) ||
                          (maxPillsToShow == 0 && markerBudget >= 11.0));
                  final showCompactDots =
                      markers.isNotEmpty &&
                      maxPillsToShow == 0 &&
                      !showOverflowBadge &&
                      markerBudget >= 6.0;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '\u2066${day.day}\u2069',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11.5,
                          height: 1.15,
                          fontWeight: (isSelected || isToday || hasEvents)
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: dayNumberColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (visibleMarkers.isNotEmpty ||
                          showOverflowBadge ||
                          showCompactDots)
                        const SizedBox(height: 2),
                      ...visibleMarkers.map((m) => _EventPillBar(marker: m)),
                      if (showOverflowBadge)
                        Text(
                          maxPillsToShow == 0
                              ? '\u2066$remainingCount\u2069'
                              : '\u2066+$remainingCount\u2069',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 8.5,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      if (showCompactDots)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: markers
                              .take(3)
                              .map(
                                (m) => Container(
                                  width: 4,
                                  height: 4,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: CalendarGridHelper.parseHexColor(
                                      m.colorHex,
                                      theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventPillBar extends StatelessWidget {
  final CalendarGridMarker marker;

  const _EventPillBar({required this.marker});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pillColor = CalendarGridHelper.parseHexColor(
      marker.colorHex,
      theme.colorScheme.primary,
    );
    final textColor = pillColor.computeLuminance() > 0.55
        ? Colors.black
        : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 1.5),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 3.0,
        vertical: 0.5,
      ),
      decoration: BoxDecoration(
        color: pillColor,
        borderRadius: BorderRadius.circular(3.0),
      ),
      child: Text(
        marker.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 8.5,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
