import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../core/prayer.dart';
import '../core/settings.dart';

/// Sends upcoming prayer times to the native home-screen widget.
///
/// The widget gets a list of upcoming times rather than one "next prayer", so it
/// can move on to the following prayer by itself without the app running.
class WidgetService {
  static const androidProvider = 'PrayerWidgetProvider';
  static const _maxEntries = 200;

  static Future<void> update(List<PrayerDay> days, AppSettings s) async {
    try {
      final now = DateTime.now();
      final upcoming = <Map<String, Object>>[];
      for (final d in days) {
        for (final (p, at) in d.entries) {
          if (p == Prayer.qiyam || !at.isAfter(now)) continue;
          upcoming.add({'name': p.label, 'at': at.millisecondsSinceEpoch});
        }
      }
      upcoming.sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
      await HomeWidget.saveWidgetData<String>(
        'upcoming',
        jsonEncode(upcoming.take(_maxEntries).toList()),
      );
      await HomeWidget.saveWidgetData<String>('city', s.city);
      await HomeWidget.updateWidget(androidName: androidProvider);
    } catch (_) {
      // The widget is optional; never let it break a refresh.
    }
  }
}
