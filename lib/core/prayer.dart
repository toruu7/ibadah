/// Prayer names and per-day prayer times.
///
/// All times are absolute instants (UTC [DateTime]s). Convert with `.toLocal()` only
/// for display, so a timezone change never shifts an alert.
library;

enum Prayer {
  fajr('Fajr'),
  sunrise('Sunrise'),
  dhuhr('Dhuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha'),
  qiyam('Qiyam');

  const Prayer(this.label);
  final String label;

  /// The five daily prayers (not Sunrise or Qiyam).
  static const obligatory = [fajr, dhuhr, asr, maghrib, isha];

  bool get isObligatory => obligatory.contains(this);
}

/// Times for one local calendar day.
///
/// [qiyam] is the start of the last third of the night that begins at this day's
/// Maghrib, so it usually falls after midnight, on the next calendar date.
class PrayerDay {
  const PrayerDay({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.qiyam,
  });

  /// Local calendar date (time part is midnight, local).
  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime qiyam;

  DateTime timeOf(Prayer p) => switch (p) {
    Prayer.fajr => fajr,
    Prayer.sunrise => sunrise,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
    Prayer.qiyam => qiyam,
  };

  /// All seven entries in chronological order.
  List<(Prayer, DateTime)> get entries => [
    for (final p in Prayer.values) (p, timeOf(p)),
  ];
}

/// A single prayer occurrence, used for "current" and "next" lookups.
class PrayerMoment {
  const PrayerMoment(this.prayer, this.at);
  final Prayer prayer;
  final DateTime at;
}
