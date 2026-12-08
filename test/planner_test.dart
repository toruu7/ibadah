import 'package:flutter_test/flutter_test.dart';
import 'package:ibadah/core/planner.dart';
import 'package:ibadah/core/prayer.dart';
import 'package:ibadah/core/prayer_calc.dart';
import 'package:ibadah/core/settings.dart';

void main() {
  const lat = 23.8103, lng = 90.4125;
  String fmt(DateTime t) => t.toIso8601String();

  List<PrayerDay> days(DateTime start, int n) =>
      PrayerCalc.days(lat, lng, start, n);

  test('ids are unique across a 30-day window with everything turned on', () {
    final s = const AppSettings(reminderMinutes: 10)
        .withPrayerEnabled(Prayer.sunrise, true)
        .withPrayerEnabled(Prayer.qiyam, true);
    final d = days(DateTime(2026, 12, 6), 31);
    final plan = AlertPlanner.plan(
      days: d,
      settings: s,
      now: DateTime.utc(2026, 12, 1),
      formatTime: fmt,
    );
    final ids = plan.map((a) => a.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(plan.length, lessThanOrEqualTo(AlertPlanner.maxAlerts));
  });

  test('the same day and prayer always gets the same id', () {
    final a = AlertPlanner.idFor(
      DateTime(2026, 12, 7),
      Prayer.asr,
      reminder: false,
    );
    final b = AlertPlanner.idFor(
      DateTime(2026, 12, 7, 18),
      Prayer.asr,
      reminder: false,
    );
    final r = AlertPlanner.idFor(
      DateTime(2026, 12, 7),
      Prayer.asr,
      reminder: true,
    );
    final next = AlertPlanner.idFor(
      DateTime(2026, 12, 8),
      Prayer.asr,
      reminder: false,
    );
    expect(a, b);
    expect(r, isNot(a));
    expect(next, isNot(a));
    expect(a, greaterThanOrEqualTo(AlertPlanner.firstPrayerId));
  });

  test('past alerts are skipped and only enabled prayers are planned', () {
    final d = days(DateTime(2026, 12, 7), 2);
    final now = d[0].dhuhr.add(const Duration(minutes: 1));
    final s = const AppSettings().withPrayerEnabled(Prayer.asr, false);
    final plan = AlertPlanner.plan(
      days: d,
      settings: s,
      now: now,
      formatTime: fmt,
    );
    expect(plan.every((a) => a.at.isAfter(now)), isTrue);
    expect(plan.any((a) => a.prayer == Prayer.asr), isFalse);
    expect(
      plan.any((a) => a.prayer == Prayer.sunrise),
      isFalse,
    ); // off by default
    expect(plan.any((a) => a.prayer == Prayer.qiyam), isFalse);
    expect(plan.where((a) => a.prayer == Prayer.maghrib).length, 2);
  });

  test('reminders fire the set minutes before obligatory prayers only', () {
    final d = days(DateTime(2026, 12, 7), 1);
    final s = const AppSettings(
      reminderMinutes: 15,
    ).withPrayerEnabled(Prayer.sunrise, true);
    final plan = AlertPlanner.plan(
      days: d,
      settings: s,
      now: DateTime.utc(2026, 1, 1),
      formatTime: fmt,
    );
    final reminders = plan.where((a) => a.kind == AlertKind.reminder).toList();
    expect(reminders.length, 5);
    for (final r in reminders) {
      expect(
        d[0].timeOf(r.prayer!).difference(r.at),
        const Duration(minutes: 15),
      );
    }
  });

  test('horizon shrinks to stay under the alarm cap', () {
    expect(AlertPlanner.horizonDays(const AppSettings()), 30);
    final heavy = const AppSettings(reminderMinutes: 5)
        .withPrayerEnabled(Prayer.sunrise, true)
        .withPrayerEnabled(Prayer.qiyam, true); // 12 alerts/day
    expect(AlertPlanner.horizonDays(heavy), 30);
    expect(
      AlertPlanner.horizonDays(heavy) * AlertPlanner.alertsPerDay(heavy),
      lessThan(AlertPlanner.maxAlerts),
    );
  });

  test('a renewal notice is booked two days before the window ends', () {
    final d = days(DateTime(2026, 12, 6), 31);
    final plan = AlertPlanner.plan(
      days: d,
      settings: const AppSettings(),
      now: DateTime.utc(2026, 12, 6),
      formatTime: fmt,
    );
    final renewal = plan.where((a) => a.kind == AlertKind.renewal).toList();
    expect(renewal.length, 1);
    expect(renewal.single.id, AlertPlanner.renewalId);
    final lastPrayer = plan.lastWhere((a) => a.kind == AlertKind.onTime).at;
    expect(lastPrayer.difference(renewal.single.at).inHours, greaterThan(36));
  });

  test('settings survive a JSON round trip', () {
    final s = const AppSettings(
      onboarded: true,
      locationMode: LocationMode.manual,
      latitude: 1.5,
      longitude: 2.5,
      city: 'X',
      reminderMinutes: 20,
      themeMode: AppThemeMode.dark,
      colorName: 'Green',
    ).withPrayerEnabled(Prayer.fajr, false);
    final back = AppSettings.decode(s.encode());
    expect(back.toJson(), s.toJson());
    expect(AppSettings.decode('not json').onboarded, isFalse);
  });
}
