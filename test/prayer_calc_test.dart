import 'package:flutter_test/flutter_test.dart';
import 'package:ibadah/core/prayer.dart';
import 'package:ibadah/core/prayer_calc.dart';
import 'package:ibadah/core/qibla.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  double localHour(DateTime utc, String zone) {
    final t = tz.TZDateTime.from(utc, tz.getLocation(zone));
    return t.hour + t.minute / 60;
  }

  group('Dhaka, 7 Dec 2026', () {
    final d = PrayerCalc.day(23.8103, 90.4125, DateTime(2026, 12, 7));

    test('times are in plausible local ranges', () {
      expect(localHour(d.fajr, 'Asia/Dhaka'), inInclusiveRange(4.5, 5.6));
      expect(localHour(d.sunrise, 'Asia/Dhaka'), inInclusiveRange(6.0, 6.8));
      expect(localHour(d.dhuhr, 'Asia/Dhaka'), inInclusiveRange(11.6, 12.2));
      expect(localHour(d.asr, 'Asia/Dhaka'), inInclusiveRange(14.6, 15.3));
      expect(localHour(d.maghrib, 'Asia/Dhaka'), inInclusiveRange(17.0, 17.5));
      expect(localHour(d.isha, 'Asia/Dhaka'), inInclusiveRange(18.2, 18.9));
    });

    test('all times are UTC instants in order', () {
      final e = d.entries.map((x) => x.$2).toList();
      for (final t in e) {
        expect(t.isUtc, isTrue);
      }
      for (var i = 1; i < e.length; i++) {
        expect(e[i].isAfter(e[i - 1]), isTrue, reason: '${d.entries[i].$1}');
      }
    });

    test('Qiyam is the last third of the night, after midnight', () {
      final nextFajr = PrayerCalc.day(
        23.8103,
        90.4125,
        DateTime(2026, 12, 8),
      ).fajr;
      final night = nextFajr.difference(d.maghrib);
      final expected = d.maghrib.add(night * 2 ~/ 3);
      expect(d.qiyam.difference(expected).inSeconds.abs(), lessThan(90));
      final q = localHour(d.qiyam, 'Asia/Dhaka');
      expect(q, inInclusiveRange(0.5, 3.5));
    });
  });

  test(
    'London across the March 2026 clock change: instants do not jump an hour',
    () {
      final before = PrayerCalc.day(51.5074, -0.1278, DateTime(2026, 3, 28));
      final after = PrayerCalc.day(51.5074, -0.1278, DateTime(2026, 3, 30));
      // In UTC, Dhuhr moves by well under 2 minutes over two days.
      int utcMinutes(DateTime t) => t.hour * 60 + t.minute;
      expect(
        (utcMinutes(after.dhuhr) - utcMinutes(before.dhuhr)).abs(),
        lessThan(3),
      );
      // Shown in London time, it moves forward by one hour with the clocks.
      final shift =
          localHour(after.dhuhr, 'Europe/London') -
          localHour(before.dhuhr, 'Europe/London');
      expect(shift, closeTo(1.0, 0.05));
    },
  );

  test(
    'Oslo in June: Fajr and Isha exist and stay in order (high-latitude rule)',
    () {
      final d = PrayerCalc.day(59.9139, 10.7522, DateTime(2026, 6, 21));
      expect(d.fajr.isBefore(d.sunrise), isTrue);
      expect(d.isha.isAfter(d.maghrib), isTrue);
      final next = PrayerCalc.day(59.9139, 10.7522, DateTime(2026, 6, 22));
      expect(d.isha.isBefore(next.fajr), isTrue);
      expect(d.qiyam.isAfter(d.maghrib) && d.qiyam.isBefore(next.fajr), isTrue);
    },
  );

  group('currentAndNext', () {
    final days = PrayerCalc.days(23.8103, 90.4125, DateTime(2026, 12, 6), 3);
    final today = days[1];

    test('between Dhuhr and Asr', () {
      final now = today.dhuhr.add(const Duration(minutes: 10));
      final (cur, next) = PrayerCalc.currentAndNext(days, now);
      expect(cur!.prayer, Prayer.dhuhr);
      expect(next!.prayer, Prayer.asr);
    });

    test('after Isha, next is tomorrow\'s Fajr (Qiyam is not a boundary)', () {
      final now = today.isha.add(const Duration(hours: 3));
      final (cur, next) = PrayerCalc.currentAndNext(days, now);
      expect(cur!.prayer, Prayer.isha);
      expect(next!.prayer, Prayer.fajr);
      expect(next.at, days[2].fajr);
    });
  });

  test('Qibla bearing from Dhaka is about 278°', () {
    expect(qiblaBearing(23.8103, 90.4125), closeTo(277.5, 1.5));
    expect(qiblaBearing(51.5074, -0.1278), closeTo(119, 1.5));
  });
}
