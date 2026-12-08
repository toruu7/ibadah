import 'package:intl/intl.dart';

import '../core/strings.dart';

/// Date and time formatting in the app's language. Call
/// `initializeDateFormatting()` once at startup before using it.
class Fmt {
  /// "5:08 AM" / "৫:০৮ AM", in local time.
  static String time(L l, DateTime t) =>
      l.n(DateFormat.jm(l.locale).format(t.toLocal()));

  /// "5:08" without AM/PM, for compact tables.
  static String shortTime(L l, DateTime t) =>
      l.n(DateFormat('h:mm', l.locale).format(t.toLocal()));

  static String pattern(L l, String pattern, DateTime t) =>
      l.n(DateFormat(pattern, l.locale).format(t));
}
