import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../core/prayer.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'format.dart';

/// Sends upcoming prayer times to the native home-screen widgets.
///
/// The widgets get a list of upcoming times rather than one "next prayer", so they
/// can move on to the following prayer by themselves without the app running.
/// Names and times are sent already formatted in the app's language.
class WidgetService {
  static const providers = ['PrayerWidgetProvider', 'PrayerWidgetSmallProvider'];
  static const _maxEntries = 200;

  static Future<void> update(
    List<PrayerDay> days,
    AppSettings s, [
    L l = L.en,
  ]) async {
    try {
      final now = DateTime.now();
      final upcoming = <Map<String, Object>>[];
      for (final d in days) {
        for (final (p, at) in d.entries) {
          if (p == Prayer.qiyam || !at.isAfter(now)) continue;
          upcoming.add({
            'name': l.prayer(p),
            'at': at.millisecondsSinceEpoch,
            'time': Fmt.time(l, at),
          });
        }
      }
      upcoming.sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
      await Future.wait([
        HomeWidget.saveWidgetData<String>(
          'upcoming',
          jsonEncode(upcoming.take(_maxEntries).toList()),
        ),
        HomeWidget.saveWidgetData<String>('city', s.city),
        HomeWidget.saveWidgetData<String>('l_next', l.widgetNext),
        HomeWidget.saveWidgetData<String>('l_then', l.widgetThen),
        HomeWidget.saveWidgetData<String>('l_in', l.widgetIn),
        HomeWidget.saveWidgetData<String>('l_open', l.widgetOpenApp),
        HomeWidget.saveWidgetData<String>('l_refresh', l.widgetToRefresh),
      ]);
      for (final p in providers) {
        await HomeWidget.updateWidget(androidName: p);
      }
    } catch (_) {
      // The widgets are optional; never let them break a refresh.
    }
  }
}
