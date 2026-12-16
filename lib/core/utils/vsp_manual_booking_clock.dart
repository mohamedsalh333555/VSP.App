import 'package:intl/intl.dart';

import 'app_date_formatter.dart';

abstract final class VSPManualBookingClock {
  static bool sameCivilDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String dayLabel(DateTime date, String locale) {
    final local = date.toLocal();
    return '${DateFormat('EEEE', locale).format(local)}, ${AppDateFormatter.formatFullDate(local, locale)}';
  }

  static String window(DateTime start, DateTime end, String locale) {
    final startTime = AppDateFormatter.formatTime(start, locale);
    final endTime = AppDateFormatter.formatTime(end, locale);
    return sameCivilDay(start, end)
        ? '$startTime – $endTime'
        : '$startTime – ${dayLabel(end, locale)} $endTime';
  }
}
