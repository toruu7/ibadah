import 'package:adhan_dart/adhan_dart.dart' hide Prayer;

import 'prayer.dart';
import 'settings.dart';

/// Calculates prayer times with the Muslim World League method and Shafi Asr.
///
/// Results are UTC instants. [localDate] is the calendar day in the phone's
/// timezone; only its year, month and day are used.
class PrayerCalc {
  static CalculationParameters _params() {
    final p = CalculationMethodParameters.muslimWorldLeague();
    p.madhab = Madhab.shafi;
    // Near the poles in summer, Fajr and Isha may not exist under MWL's angles.
    // This rule splits the night into sevenths so those times always exist.
    p.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
    return p;
  }

  /// Times for [localDate] at the saved location, with the user's per-prayer
  /// adjustments applied. The settings must have a location.
  static PrayerDay forSettings(AppSettings s, DateTime localDate) =>
      day(s.latitude!, s.longitude!, localDate, adjust: s.adjust);

  /// [count] consecutive days from [start] for the saved location.
  static List<PrayerDay> daysForSettings(
    AppSettings s,
    DateTime start,
    int count,
  ) => [
    for (var i = 0; i < count; i++)
      forSettings(s, DateTime(start.year, start.month, start.day + i)),
  ];

  /// [adjust] adds minutes to individual prayers (negative = earlier). Qiyam is
  /// derived from the adjusted Maghrib and next Fajr.
  static PrayerDay day(
    double lat,
    double lng,
    DateTime localDate, {
    Map<Prayer, int> adjust = const {},
  }) {
    DateTime adj(DateTime t, Prayer p) =>
        t.toUtc().add(Duration(minutes: adjust[p] ?? 0));
    final coords = Coordinates(lat, lng);
    final params = _params();
    final d = DateTime(localDate.year, localDate.month, localDate.day);
    final today = PrayerTimes(
      coordinates: coords,
      date: d,
      calculationParameters: params,
    );

    final maghrib = adj(today.maghrib, Prayer.maghrib);
    final nextFajr = adj(today.fajrAfter, Prayer.fajr);
    // Last third of the night between this Maghrib and the next Fajr.
    final night = nextFajr.difference(maghrib);
    final qiyam = maghrib.add(night * 2 ~/ 3);

    return PrayerDay(
      date: d,
      fajr: adj(today.fajr, Prayer.fajr),
      sunrise: adj(today.sunrise, Prayer.sunrise),
      dhuhr: adj(today.dhuhr, Prayer.dhuhr),
      asr: adj(today.asr, Prayer.asr),
      maghrib: maghrib,
      isha: adj(today.isha, Prayer.isha),
      qiyam: qiyam,
    );
  }

  /// [count] consecutive days starting at [start] (a local date).
  static List<PrayerDay> days(
    double lat,
    double lng,
    DateTime start,
    int count,
  ) => [
    for (var i = 0; i < count; i++)
      day(lat, lng, DateTime(start.year, start.month, start.day + i)),
  ];

  /// The prayer period we are in now and the one that comes next.
  ///
  /// [days] should cover yesterday, today and tomorrow. Sunrise counts as a
  /// boundary (end of Fajr) but Qiyam does not, since it falls inside Isha time.
  static (PrayerMoment?, PrayerMoment?) currentAndNext(
    List<PrayerDay> days,
    DateTime now,
  ) {
    final moments = <PrayerMoment>[
      for (final d in days)
        for (final (p, at) in d.entries)
          if (p != Prayer.qiyam) PrayerMoment(p, at),
    ]..sort((a, b) => a.at.compareTo(b.at));
    PrayerMoment? current;
    PrayerMoment? next;
    for (final m in moments) {
      if (!m.at.isAfter(now)) {
        current = m;
      } else {
        next = m;
        break;
      }
    }
    return (current, next);
  }
}
