import 'package:flutter_test/flutter_test.dart';
import 'package:ibadah/core/hijri.dart';
import 'package:ibadah/core/planner.dart';
import 'package:ibadah/core/prayer.dart';
import 'package:ibadah/core/prayer_calc.dart';
import 'package:ibadah/core/settings.dart';
import 'package:ibadah/core/strings.dart';

const dhaka = AppSettings(latitude: 23.81, longitude: 90.41);

void main() {
  test('adjustments shift only the chosen prayers', () {
    final d = DateTime(2026, 6, 1);
    final base = PrayerCalc.forSettings(dhaka, d);
    final s = dhaka.withAdjust(Prayer.fajr, -5).withAdjust(Prayer.isha, 10);
    final adj = PrayerCalc.forSettings(s, d);
    expect(base.fajr.difference(adj.fajr), const Duration(minutes: 5));
    expect(adj.isha.difference(base.isha), const Duration(minutes: 10));
    expect(adj.dhuhr, base.dhuhr);
  });

  test('adjusting back to 0 removes the entry', () {
    final s = dhaka.withAdjust(Prayer.asr, 3).withAdjust(Prayer.asr, 0);
    expect(s.adjust, isEmpty);
    expect(dhaka.withAdjust(Prayer.asr, 99).adjustOf(Prayer.asr), 30);
  });

  test('new settings survive a JSON round trip', () {
    final s = dhaka
        .withStyle(Prayer.dhuhr, AlertStyle.vibrate)
        .withAdjust(Prayer.maghrib, 2)
        .copyWith(hijriOffset: -1, language: AppLanguage.bn, suhoorMinutes: 60);
    final back = AppSettings.decode(s.encode());
    expect(back.styleOf(Prayer.dhuhr), AlertStyle.vibrate);
    expect(back.styleOf(Prayer.fajr), AlertStyle.sound);
    expect(back.adjustOf(Prayer.maghrib), 2);
    expect(back.hijriOffset, -1);
    expect(back.language, AppLanguage.bn);
    expect(back.suhoorMinutes, 60);
  });

  test('old saved settings load with new defaults', () {
    final s = AppSettings.decode('{"onboarded":true,"latitude":1,"longitude":2}');
    expect(s.suhoorMinutes, 45);
    expect(s.hijriOffset, 0);
    expect(s.language, AppLanguage.system);
    expect(s.styles, isEmpty);
  });

  test('hijri offset moves the date', () {
    final d = DateTime(2027, 2, 20);
    final a = HijriDate.of(d, 0);
    final b = HijriDate.of(d, 1);
    expect(a.isRamadan, isTrue);
    expect(b.day == a.day + 1 || b.day == 1, isTrue);
  });

  List<PlannedAlert> planFor(AppSettings s, DateTime start, int n) =>
      AlertPlanner.plan(
        days: PrayerCalc.daysForSettings(s, start, n),
        settings: s,
        now: start.subtract(const Duration(days: 1)),
        formatTime: (t) => t.toIso8601String(),
      );

  test('Suhoor alarm only in Ramadan, before Fajr', () {
    final ramadan = planFor(dhaka, DateTime(2027, 2, 20), 3);
    final suhoor = ramadan.where((a) => a.kind == AlertKind.suhoor).toList();
    expect(suhoor, hasLength(3));
    final days = PrayerCalc.daysForSettings(dhaka, DateTime(2027, 2, 20), 3);
    expect(
      days[0].fajr.difference(suhoor[0].at),
      const Duration(minutes: 45),
    );
    final ids = ramadan.map((a) => a.id).toSet();
    expect(ids.length, ramadan.length, reason: 'ids must be unique');

    final june = planFor(dhaka, DateTime(2026, 6, 1), 3);
    expect(june.where((a) => a.kind == AlertKind.suhoor), isEmpty);

    final off = planFor(dhaka.copyWith(suhoorMinutes: 0), DateTime(2027, 2, 20), 3);
    expect(off.where((a) => a.kind == AlertKind.suhoor), isEmpty);
  });

  test('alert style is carried on the planned alert', () {
    final s = dhaka.withStyle(Prayer.asr, AlertStyle.silent);
    final plan = planFor(s, DateTime(2026, 6, 1), 3);
    final asr = plan.firstWhere((a) => a.prayer == Prayer.asr);
    final fajr = plan.firstWhere((a) => a.prayer == Prayer.fajr);
    expect(asr.style, AlertStyle.silent);
    expect(fajr.style, AlertStyle.sound);
  });

  test('Bangla text and digits', () {
    expect(L.bn.n('5:08'), '৫:০৮');
    expect(L.bn.prayer(Prayer.fajr), 'ফজর');
    expect(L.bn.alertBody(Prayer.isha, 'x'), contains('ইশার'));
    expect(L.bn.alertBody(Prayer.fajr, 'x'), contains('ফজরের'));
    expect(L.of(AppLanguage.system, 'bn'), same(L.bn));
    expect(L.of(AppLanguage.en, 'bn'), same(L.en));
    final plan = AlertPlanner.plan(
      days: PrayerCalc.daysForSettings(dhaka, DateTime(2026, 6, 1), 3),
      settings: dhaka,
      now: DateTime(2026, 5, 31),
      formatTime: (t) => 't',
      l: L.bn,
    );
    expect(plan.first.title, 'ফজর');
  });
}
