import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show Color;

/// Pure-Dart / lightweight DST-safe calendar grid, UTC parsing, and localized
/// formatting helpers shared by Course Calendar and Global Calendar.
class CalendarGridHelper {
  const CalendarGridHelper._();

  static const int maxGridWeeks = 6;
  static const int daysPerWeek = 7;
  static const int maxMultiDaySpanDays = 366;
  static const int minCalendarYear = 2020;
  static const int maxCalendarYear = 2035;

  static final RegExp _isoOffsetPattern = RegExp(
    r'(?:Z|[+-]\d{2}:?\d{2})$',
    caseSensitive: false,
  );
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Returns whether [value] matches canonical UUID/GUID format.
  static bool isUuid(String value) => _uuidPattern.hasMatch(value.trim());

  /// Egypt/MENA weekend days: Friday & Saturday (Sunday is a normal workday).
  static bool isWeekend(DateTime day) =>
      day.weekday == DateTime.friday || day.weekday == DateTime.saturday;

  /// Clamps [date] inclusively between [firstDate] and [lastDate] at local day
  /// precision so date pickers never throw out-of-range assertions.
  static DateTime clampDate(
    DateTime date,
    DateTime firstDate,
    DateTime lastDate,
  ) {
    final target = DateTime(date.year, date.month, date.day);
    final first = DateTime(firstDate.year, firstDate.month, firstDate.day);
    final last = DateTime(lastDate.year, lastDate.month, lastDate.day);
    if (last.isBefore(first)) return first;
    if (target.isBefore(first)) return first;
    if (target.isAfter(last)) return last;
    return target;
  }

  /// Clamps [month] to the first day of a month within `[minYear..maxYear]`.
  static DateTime clampMonth(
    DateTime month, {
    int minYear = minCalendarYear,
    int maxYear = maxCalendarYear,
  }) {
    final clampedYear = month.year.clamp(minYear, maxYear);
    return DateTime(clampedYear, month.month, 1);
  }

  /// Parses a backend ISO-8601 timestamp defensively into UTC, appending `'Z'`
  /// when the backend omits timezone offset info.
  static DateTime? parseUtcTimestamp(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc();
    final trimmed = raw.toString().trim();
    if (trimmed.isEmpty) return null;
    final normalized = _isoOffsetPattern.hasMatch(trimmed)
        ? trimmed
        : '${trimmed}Z';
    return DateTime.tryParse(normalized)?.toUtc();
  }

  /// Normalizes any [DateTime] into a local calendar day key `(y, m, d)`.
  static DateTime localDateKey(DateTime dt) {
    final local = dt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Returns whether two dates fall on the same local calendar day.
  static bool isSameLocalDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  /// Returns `date` shifted by [deltaMonths] using DST-safe calendar arithmetic,
  /// clamping the day-of-month to the target month's last day.
  static DateTime addMonthsClamped(DateTime date, int deltaMonths) {
    final targetFirst = DateTime(date.year, date.month + deltaMonths, 1);
    final lastDay = DateTime(targetFirst.year, targetFirst.month + 1, 0).day;
    final clampedDay = date.day > lastDay ? lastDay : date.day;
    return DateTime(targetFirst.year, targetFirst.month, clampedDay);
  }

  /// Builds the `6 x 7 = 42` DST-safe local cell dates for [year]/[month],
  /// starting on Saturday when [startOnSaturday] is true, otherwise Sunday.
  static List<DateTime> buildMonthGridDays(
    int year,
    int month, {
    bool startOnSaturday = false,
  }) {
    final firstOfMonth = DateTime(year, month, 1);
    final leadingDays = startOnSaturday
        ? (firstOfMonth.weekday + 1) % daysPerWeek
        : firstOfMonth.weekday % daysPerWeek;
    const totalCells = maxGridWeeks * daysPerWeek;

    return List<DateTime>.generate(
      totalCells,
      (index) => DateTime(year, month, 1 - leadingDays + index),
      growable: false,
    );
  }

  /// Returns the 7 ordered sample dates starting at the configured week start
  /// (`Saturday` or `Sunday`) for localized weekday header formatting.
  static List<DateTime> weekdayHeaderSamples({bool startOnSaturday = false}) {
    // 2026-01-03 is a Saturday; 2026-01-04 is a Sunday.
    final startDay = startOnSaturday ? 3 : 4;
    return List<DateTime>.generate(
      daysPerWeek,
      (i) => DateTime(2026, 1, startDay + i),
      growable: false,
    );
  }

  /// Groups [items] by local calendar day keys (`DateTime(y, m, d)`), expanding
  /// multi-day spans cleanly without bleeding `00:00` endings onto the next day.
  static Map<DateTime, List<T>> groupEventsByLocalDate<T>(
    Iterable<T> items, {
    required DateTime Function(T item) startOf,
    required DateTime Function(T item) endOf,
  }) {
    final grouped = <DateTime, List<T>>{};
    for (final item in items) {
      final startLocal = startOf(item).toLocal();
      final endLocal = endOf(item).toLocal();
      final startDay = DateTime(
        startLocal.year,
        startLocal.month,
        startLocal.day,
      );

      if (!endLocal.isAfter(startLocal)) {
        grouped.putIfAbsent(startDay, () => <T>[]).add(item);
        continue;
      }

      var endDay = DateTime(endLocal.year, endLocal.month, endLocal.day);
      final endsAtExactMidnight =
          endLocal.hour == 0 &&
          endLocal.minute == 0 &&
          endLocal.second == 0 &&
          endLocal.millisecond == 0 &&
          endLocal.microsecond == 0;
      if (endsAtExactMidnight && endDay.isAfter(startDay)) {
        endDay = DateTime(endDay.year, endDay.month, endDay.day - 1);
      }

      var cursor = startDay;
      var steps = 0;
      while (!cursor.isAfter(endDay) && steps < maxMultiDaySpanDays) {
        grouped.putIfAbsent(cursor, () => <T>[]).add(item);
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
        steps++;
      }
    }

    return grouped.map(
      (day, dayItems) => MapEntry<DateTime, List<T>>(
        day,
        List<T>.unmodifiable(
          List<T>.of(dayItems)
            ..sort((a, b) => startOf(a).compareTo(startOf(b))),
        ),
      ),
    );
  }

  /// Parses `#RRGGBB`, `#RGB`, or `#AARRGGBB` hex strings safely.
  static Color parseHexColor(String? colorHex, Color fallback) {
    if (colorHex == null || colorHex.trim().isEmpty) return fallback;
    var hex = colorHex.replaceAll('#', '').trim();
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length != 8) return fallback;
    final parsed = int.tryParse(hex, radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  /// Formats a localized day header (`Today, Dec 15` / `Tomorrow, ...` / `Monday, Dec 15`).
  static String formatDateHeader(
    DateTime date, {
    required String todayLabel,
    required String tomorrowLabel,
    required String yesterdayLabel,
    String? locale,
    DateTime? nowOverride,
  }) {
    final local = date.toLocal();
    final now = (nowOverride ?? DateTime.now()).toLocal();
    final utcTarget = DateTime.utc(local.year, local.month, local.day);
    final utcToday = DateTime.utc(now.year, now.month, now.day);
    final dayDiff = utcTarget.difference(utcToday).inDays;
    final monthDay = DateFormat('MMM d', locale).format(local);

    if (dayDiff == 0) return '$todayLabel, \u2066$monthDay\u2069';
    if (dayDiff == 1) return '$tomorrowLabel, \u2066$monthDay\u2069';
    if (dayDiff == -1) return '$yesterdayLabel, \u2066$monthDay\u2069';
    final weekday = DateFormat('EEEE', locale).format(local);
    return '$weekday, \u2066$monthDay\u2069';
  }

  /// Formats start-end times (`\u20669:00 AM – 10:00 AM\u2069`), collapsing to
  /// a single timestamp (`\u206611:59 PM\u2069`) when `start == end` (e.g. `AutoAssignment`).
  static String formatTimeRange(
    DateTime start,
    DateTime end, {
    String? locale,
  }) {
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    final startStr = DateFormat.jm(locale).format(localStart);
    if (localEnd.difference(localStart).abs() < const Duration(seconds: 1)) {
      return '\u2066$startStr\u2069';
    }
    final endStr = DateFormat.jm(locale).format(localEnd);
    return '\u2066$startStr – $endStr\u2069';
  }
}
