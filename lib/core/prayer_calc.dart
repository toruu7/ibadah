import 'package:adhan_dart/adhan_dart.dart' hide Prayer;

import 'prayer.dart';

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

  static PrayerDay day(double lat, double lng, DateTime localDate) {
    final coords = Coordinates(lat, lng);
    final params = _params();
    final d = DateTime(localDate.year, localDate.month, localDate.day);
    final today = PrayerTimes(
      coordinates: coords,
      date: d,
      calculationParameters: params,
    );

    final maghrib = today.maghrib.toUtc();
    final nextFajr = today.fajrAfter.toUtc();
    // Last third of the night between this Maghrib and the next Fajr.
    final night = nextFajr.difference(maghrib);
    final qiyam = maghrib.add(night * 2 ~/ 3);

    return PrayerDay(
      date: d,
      fajr: today.fajr.toUtc(),
      sunrise: today.sunrise.toUtc(),
      dhuhr: today.dhuhr.toUtc(),
      asr: today.asr.toUtc(),
      maghrib: maghrib,
      isha: today.isha.toUtc(),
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
