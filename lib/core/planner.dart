import 'hijri.dart';
import 'prayer.dart';
import 'settings.dart';
import 'strings.dart';

enum AlertKind { onTime, reminder, suhoor, renewal }

/// One notification to book with the system alarm service.
class PlannedAlert {
  const PlannedAlert({
    required this.id,
    required this.kind,
    required this.at,
    required this.title,
    required this.body,
    this.prayer,
    this.style = AlertStyle.sound,
  });

  final int id;
  final AlertKind kind;
  final Prayer? prayer;
  final AlertStyle style;

  /// Absolute instant (UTC).
  final DateTime at;
  final String title;
  final String body;

  @override
  String toString() => 'PlannedAlert($id, $kind, $prayer, $at)';
}

/// Turns prayer times and settings into a list of alerts. No I/O, no plugins.
class AlertPlanner {
  /// Ids below this are reserved for fixed notifications (tests, renewal notice).
  static const firstPrayerId = 1000;
  static const renewalId = 1;
  static const testNowId = 2;
  static const testScheduledId = 3;

  /// Android allows roughly 500 pending alarms per app; stay well below that.
  static const maxAlerts = 400;
  static const maxDays = 30;

  static final _epoch = DateTime.utc(2024, 1, 1);

  /// Stable id for an alert: the same day, prayer and kind always map to the same id,
  /// so rescheduling replaces an alert instead of adding a duplicate.
  static int idFor(DateTime localDate, Prayer p, {required bool reminder}) =>
      _base(localDate) + p.index * 2 + (reminder ? 1 : 0);

  /// Id of the Ramadan Suhoor alarm on [localDate] (slot 14 of the day's 16).
  static int suhoorIdFor(DateTime localDate) => _base(localDate) + 14;

  static int _base(DateTime localDate) {
    final day = DateTime.utc(
      localDate.year,
      localDate.month,
      localDate.day,
    ).difference(_epoch).inDays;
    return firstPrayerId + day * 16;
  }

  /// Alerts booked per day with these settings.
  static int alertsPerDay(AppSettings s) {
    var n = 0;
    for (final p in Prayer.values) {
      if (!s.isEnabled(p)) continue;
      n++;
      if (p.isObligatory && s.reminderMinutes > 0) n++;
    }
    // Suhoor alarms only exist in Ramadan, but budget for them all year so the
    // horizon doesn't change when Ramadan starts.
    if (s.suhoorMinutes > 0) n++;
    return n;
  }

  /// How many days ahead to book: as many as fit under [maxAlerts], up to [maxDays].
  static int horizonDays(AppSettings s) {
    final perDay = alertsPerDay(s);
    if (perDay == 0) return maxDays;
    return ((maxAlerts - 1) ~/ perDay).clamp(1, maxDays);
  }

  /// Builds the alert list.
  ///
  /// [days] must be consecutive local days starting today (or yesterday, so that a
  /// Qiyam after midnight is not missed). Alerts at or before [now] are skipped.
  /// [formatTime] renders an instant for display, e.g. "5:02 AM".
  static List<PlannedAlert> plan({
    required List<PrayerDay> days,
    required AppSettings settings,
    required DateTime now,
    required String Function(DateTime) formatTime,
    L l = L.en,
  }) {
    final out = <PlannedAlert>[];
    for (final day in days) {
      for (final (prayer, at) in day.entries) {
        if (!settings.isEnabled(prayer)) continue;
        final t = formatTime(at);
        final style = settings.styleOf(prayer);
        if (at.isAfter(now)) {
          out.add(
            PlannedAlert(
              id: idFor(day.date, prayer, reminder: false),
              kind: AlertKind.onTime,
              prayer: prayer,
              style: style,
              at: at,
              title: l.alertTitle(prayer),
              body: l.alertBody(prayer, t),
            ),
          );
        }
        final mins = settings.reminderMinutes;
        if (prayer.isObligatory && mins > 0) {
          final r = at.subtract(Duration(minutes: mins));
          if (r.isAfter(now)) {
            out.add(
              PlannedAlert(
                id: idFor(day.date, prayer, reminder: true),
                kind: AlertKind.reminder,
                prayer: prayer,
                style: style,
                at: r,
                title: l.reminderTitle(prayer, mins),
                body: l.reminderBody(prayer, t),
              ),
            );
          }
        }
      }

      // Ramadan: wake-up alarm before Fajr, always with sound.
      final suhoor = settings.suhoorMinutes;
      if (suhoor > 0 &&
          HijriDate.of(day.date, settings.hijriOffset).isRamadan) {
        final at = day.fajr.subtract(Duration(minutes: suhoor));
        if (at.isAfter(now)) {
          out.add(
            PlannedAlert(
              id: suhoorIdFor(day.date),
              kind: AlertKind.suhoor,
              prayer: Prayer.fajr,
              at: at,
              title: l.suhoorTitle,
              body: l.suhoorBody(formatTime(day.fajr), suhoor),
            ),
          );
        }
      }
    }

    // Two days before the booked alerts run out, ask the user to open the app.
    // Skipped when nothing else is booked: there is nothing to keep running.
    if (days.length >= 3 && out.isNotEmpty) {
      final at = days[days.length - 3].dhuhr.add(const Duration(minutes: 30));
      if (at.isAfter(now)) {
        out.add(
          PlannedAlert(
            id: renewalId,
            kind: AlertKind.renewal,
            at: at,
            title: l.renewalTitle,
            body: l.renewalBody,
          ),
        );
      }
    }

    out.sort((a, b) => a.at.compareTo(b.at));
    return out.length > maxAlerts ? out.sublist(0, maxAlerts) : out;
  }
}
