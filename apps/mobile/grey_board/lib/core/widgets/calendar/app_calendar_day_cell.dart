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

    const maxVisible = 2;
    final visibleMarkers = markers.take(maxVisible).toList(growable: false);
    final overflowCount = markers.length - visibleMarkers.length;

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
            padding: const EdgeInsets.fromLTRB(2.0, 3.0, 2.0, 2.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '\u2066${day.day}\u2069',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: (isSelected || isToday || hasEvents)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: dayNumberColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                ...visibleMarkers.map((m) => _EventPillBar(marker: m)),
                if (overflowCount > 0)
                  Text(
                    '\u2066+$overflowCount\u2069',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 8.5,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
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
