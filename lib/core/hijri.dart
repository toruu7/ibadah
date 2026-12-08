import 'package:hijri/hijri_calendar.dart';

import 'strings.dart';

/// A Hijri date after the user's day offset.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;

  bool get isRamadan => month == 9;

  /// [localDate] is a phone-local calendar day; [offset] is the user's
  /// adjustment for local moon sighting.
  factory HijriDate.of(DateTime localDate, int offset) {
    final d = DateTime(localDate.year, localDate.month, localDate.day + offset);
    final h = HijriCalendar.fromDate(d);
    return HijriDate(h.hYear, h.hMonth, h.hDay);
  }

  String format(L l) =>
      '${l.hijriMonths[month - 1]} ${l.n(day)}, ${l.n(year)} ${l.ah}';
}
