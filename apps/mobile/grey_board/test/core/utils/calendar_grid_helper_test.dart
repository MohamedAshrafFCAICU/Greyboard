import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/utils/calendar_grid_helper.dart';

void main() {
  group('CalendarGridHelper', () {
    test('parseUtcTimestamp appends Z when timezone offset is absent', () {
      final parsed = CalendarGridHelper.parseUtcTimestamp(
        '2026-12-15T09:30:00',
      );
      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isTrue);
      expect(parsed, equals(DateTime.utc(2026, 12, 15, 9, 30)));

      final withOffset = CalendarGridHelper.parseUtcTimestamp(
        '2026-12-15T11:30:00+02:00',
      );
      expect(withOffset, equals(DateTime.utc(2026, 12, 15, 9, 30)));
    });

    test(
      'buildMonthGridDays generates 42 DST-safe cells starting Sun or Sat',
      () {
        final sunGrid = CalendarGridHelper.buildMonthGridDays(2026, 12);
        expect(sunGrid, hasLength(42));
        expect(sunGrid.first.weekday, equals(DateTime.sunday));
        expect(sunGrid.first, equals(DateTime(2026, 11, 29)));

        final satGrid = CalendarGridHelper.buildMonthGridDays(
          2026,
          12,
          startOnSaturday: true,
        );
        expect(satGrid, hasLength(42));
        expect(satGrid.first.weekday, equals(DateTime.saturday));
        expect(satGrid.first, equals(DateTime(2026, 11, 28)));
      },
    );

    test('groupEventsByLocalDate prevents 00:00 end bleed onto next day', () {
      final events = [
        (
          id: 'e1',
          start: DateTime(2026, 12, 10, 9, 0),
          end: DateTime(2026, 12, 11, 0, 0),
        ),
        (
          id: 'e2',
          start: DateTime(2026, 12, 10, 14, 0),
          end: DateTime(2026, 12, 11, 10, 0),
        ),
      ];
      final grouped = CalendarGridHelper.groupEventsByLocalDate(
        events,
        startOf: (e) => e.start,
        endOf: (e) => e.end,
      );

      expect(grouped[DateTime(2026, 12, 10)]!.map((e) => e.id), ['e1', 'e2']);
      expect(grouped[DateTime(2026, 12, 11)]!.map((e) => e.id), ['e2']);
    });

    test('addMonthsClamped clamps Jan 31 to Feb 28 safely', () {
      final clamped = CalendarGridHelper.addMonthsClamped(
        DateTime(2026, 1, 31),
        1,
      );
      expect(clamped, equals(DateTime(2026, 2, 28)));
    });

    test(
      'formatTimeRange collapses identical start/end to single isolated time',
      () {
        final instant = DateTime(2026, 12, 15, 23, 59);
        final single = CalendarGridHelper.formatTimeRange(instant, instant);
        expect(single.startsWith('\u2066'), isTrue);
        expect(single.endsWith('\u2069'), isTrue);
        expect(single.contains('–'), isFalse);

        final range = CalendarGridHelper.formatTimeRange(
          DateTime(2026, 12, 15, 9, 0),
          DateTime(2026, 12, 15, 10, 30),
        );
        expect(range.contains('–'), isTrue);
        expect(range.startsWith('\u2066'), isTrue);
        expect(range.endsWith('\u2069'), isTrue);
      },
    );

    test(
      'formatDateHeader handles Today, Tomorrow, Yesterday, and weekday',
      () {
        final now = DateTime(2026, 12, 15, 18, 0);
        expect(
          CalendarGridHelper.formatDateHeader(
            DateTime(2026, 12, 15),
            todayLabel: 'Today',
            tomorrowLabel: 'Tomorrow',
            yesterdayLabel: 'Yesterday',
            nowOverride: now,
          ),
          startsWith('Today, \u2066'),
        );
        expect(
          CalendarGridHelper.formatDateHeader(
            DateTime(2026, 12, 16),
            todayLabel: 'Today',
            tomorrowLabel: 'Tomorrow',
            yesterdayLabel: 'Yesterday',
            nowOverride: now,
          ),
          startsWith('Tomorrow, \u2066'),
        );
        expect(
          CalendarGridHelper.formatDateHeader(
            DateTime(2026, 12, 14),
            todayLabel: 'Today',
            tomorrowLabel: 'Tomorrow',
            yesterdayLabel: 'Yesterday',
            nowOverride: now,
          ),
          startsWith('Yesterday, \u2066'),
        );
      },
    );

    test('isWeekend marks Friday and Saturday only (Sunday is workday)', () {
      // 2026-12-18 is Friday, 2026-12-19 is Saturday, 2026-12-20 is Sunday.
      expect(CalendarGridHelper.isWeekend(DateTime(2026, 12, 18)), isTrue);
      expect(CalendarGridHelper.isWeekend(DateTime(2026, 12, 19)), isTrue);
      expect(CalendarGridHelper.isWeekend(DateTime(2026, 12, 20)), isFalse);
      expect(CalendarGridHelper.isWeekend(DateTime(2026, 12, 21)), isFalse);
    });

    test('clampDate clamps out-of-range dates safely to first/last bounds', () {
      final first = DateTime(2020, 1, 1);
      final last = DateTime(2035, 12, 31);
      expect(
        CalendarGridHelper.clampDate(DateTime(2000, 1, 15), first, last),
        equals(first),
      );
      expect(
        CalendarGridHelper.clampDate(DateTime(2040, 5, 10), first, last),
        equals(last),
      );
      expect(
        CalendarGridHelper.clampDate(
          DateTime(2026, 12, 16, 14, 30),
          first,
          last,
        ),
        equals(DateTime(2026, 12, 16)),
      );
    });

    test('isUuid detects canonical GUID strings accurately', () {
      expect(
        CalendarGridHelper.isUuid('4b2f9cea-5b74-427e-d490-08df5873b2f7'),
        isTrue,
      );
      expect(CalendarGridHelper.isUuid('Mohammed Raees'), isFalse);
      expect(CalendarGridHelper.isUuid(''), isFalse);
    });
  });
}
