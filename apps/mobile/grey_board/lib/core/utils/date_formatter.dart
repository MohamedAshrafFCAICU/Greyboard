import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Custom English messages for timeago
class CustomEnglishMessages extends timeago.EnMessages {
  @override
  String aDay(int hours) => '1 day ago';

  @override
  String aboutAMinute(int minutes) => '$minutes min ago';

  @override
  String aboutAMonth(int days) => '1 month ago';

  @override
  String aboutAnHour(int minutes) => '1 hour ago';

  @override
  String aboutAYear(int year) => '1 year ago';

  @override
  String days(int days) => '$days days ago';

  @override
  String hours(int hours) => '$hours hours ago';

  @override
  String minutes(int minutes) => '$minutes min ago';

  @override
  String months(int months) => '$months months ago';

  @override
  String prefixAgo() => '';

  @override
  String prefixFromNow() => '';

  @override
  String suffixAgo() => '';

  @override
  String suffixFromNow() => '';

  @override
  String years(int years) => '$years years ago';

  @override
  String lessThanOneMinute(int seconds) => 'just now';
}

/// Custom Arabic messages for timeago
class CustomArabicMessages extends timeago.ArMessages {
  static String toArabicIndic(dynamic number) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number.toString().split('').map((char) {
      final digit = int.tryParse(char);
      return digit != null ? arabicDigits[digit] : char;
    }).join();
  }

  @override
  String prefixAgo() => 'منذ';

  @override
  String prefixFromNow() => 'بعد';

  @override
  String suffixAgo() => '';

  @override
  String suffixFromNow() => '';

  @override
  String lessThanOneMinute(int seconds) => 'منذ لحظات';

  @override
  String aboutAMinute(int minutes) => 'دقيقة واحدة';

  @override
  String minutes(int minutes) {
    if (minutes == 1) return 'دقيقة واحدة';
    if (minutes == 2) return 'دقيقتين';
    final m = toArabicIndic(minutes);
    if (minutes >= 3 && minutes <= 10) return '$m دقائق';
    return '$m دقيقة';
  }

  @override
  String aboutAnHour(int minutes) => 'ساعة تقريباً';

  @override
  String hours(int hours) {
    if (hours == 1) return 'ساعة واحدة';
    if (hours == 2) return 'ساعتين';
    final h = toArabicIndic(hours);
    if (hours >= 3 && hours <= 10) return '$h ساعات';
    return '$h ساعة';
  }

  @override
  String aDay(int hours) => 'يوم';

  @override
  String days(int days) {
    if (days == 1) return 'يوم';
    if (days == 2) return 'يومين';
    final d = toArabicIndic(days);
    if (days >= 3 && days <= 10) return '$d أيام';
    return '$d يوماً';
  }

  @override
  String aboutAMonth(int days) => 'شهر تقريباً';

  @override
  String months(int months) {
    if (months == 1) return 'شهر';
    if (months == 2) return 'شهرين';
    final m = toArabicIndic(months);
    if (months >= 3 && months <= 10) return '$m أشهر';
    return '$m شهراً';
  }

  @override
  String aboutAYear(int year) => 'سنة تقريباً';

  @override
  String years(int years) {
    if (years == 1) return 'سنة';
    if (years == 2) return 'سنتين';
    final y = toArabicIndic(years);
    if (years >= 3 && years <= 10) return '$y سنوات';
    return '$y سنة';
  }
}

/// A unified utility class for formatting dates and durations.
class DateFormatter {
  static bool _isInitialized = false;

  static void init() {
    if (!_isInitialized) {
      timeago.setLocaleMessages('en', CustomEnglishMessages());
      timeago.setLocaleMessages('en_custom', CustomEnglishMessages());
      timeago.setLocaleMessages('ar', CustomArabicMessages());
      _isInitialized = true;
    }
  }

  static String formatSmart(DateTime dateTime, [String? locale]) {
    init();
    final localDateTime = dateTime.toLocal();
    final now = DateTime.now();
    final difference = now.difference(localDateTime).abs();

    if (difference.inDays < 7) {
      final adjustedDate = now.subtract(difference);
      final timeagoLocale = (locale != null && locale.startsWith('ar'))
          ? 'ar'
          : 'en';
      return timeago.format(adjustedDate, locale: timeagoLocale);
    } else if (localDateTime.year == now.year) {
      return DateFormat('MMM d', locale).format(localDateTime);
    } else {
      return DateFormat('MMM d, yyyy', locale).format(localDateTime);
    }
  }

  static String formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static String toApiUtcIso8601String(DateTime dateTime) {
    final utc = dateTime.toUtc();
    final iso = utc.toIso8601String();
    final noFraction = iso.contains('.')
        ? iso.split('.').first
        : (iso.endsWith('Z') ? iso.substring(0, iso.length - 1) : iso);
    return '${noFraction}Z';
  }
}
