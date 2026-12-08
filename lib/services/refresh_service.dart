import 'dart:ui' show PlatformDispatcher;

import 'package:logger/logger.dart';

import '../core/planner.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'format.dart';
import 'location_service.dart';
import 'notification_scheduler.dart';
import 'store.dart';
import 'widget_service.dart';

/// The one entry point that recalculates times and rebooks alerts.
///
/// Safe to call repeatedly: alert ids are stable, so a second run replaces alerts
/// instead of duplicating them. Calls are queued so two runs never overlap.
class RefreshService {
  static final _log = Logger();
  static Future<RefreshStatus>? _running;

  /// Moving further than this re-runs the (network) city-name lookup.
  static const cityLookupKm = 25.0;

  static Future<RefreshStatus> refresh(
    String reason, {
    bool useGps = true,
  }) async {
    while (_running != null) {
      await _running;
    }
    final f = _refresh(reason, useGps);
    _running = f;
    try {
      return await f;
    } finally {
      _running = null;
    }
  }

  static Future<RefreshStatus> _refresh(String reason, bool useGps) async {
    var s = await Store.loadSettings();
    String? error;
    try {
      if (useGps && s.locationMode == LocationMode.auto) {
        s = await _updateLocation(s);
      }
      if (!s.hasLocation) {
        final st = RefreshStatus(
          lastRefresh: DateTime.now(),
          reason: reason,
          error: 'No location set. Choose a city or allow location.',
        );
        await NotificationScheduler.apply(const []);
        await Store.saveStatus(st);
        return st;
      }

      final now = DateTime.now();
      final horizon = AlertPlanner.horizonDays(s);
      // Start yesterday so tonight's Qiyam (after midnight) is included.
      final days = PrayerCalc.daysForSettings(
        s,
        DateTime(now.year, now.month, now.day - 1),
        horizon + 1,
      );
      final l = L.of(
        s.language,
        PlatformDispatcher.instance.locale.languageCode,
      );
      final plan = AlertPlanner.plan(
        days: days,
        settings: s,
        now: now,
        formatTime: (t) => Fmt.time(l, t),
        l: l,
      );
      final result = await NotificationScheduler.apply(plan);
      await WidgetService.update(days, s, l);

      final prayerAlerts = plan.where(
        (a) => a.kind == AlertKind.onTime || a.kind == AlertKind.reminder,
      );
      final st = RefreshStatus(
        lastRefresh: now,
        reason: reason,
        scheduledThrough: prayerAlerts.isEmpty
            ? null
            : prayerAlerts.last.at.toLocal(),
        alertCount: result.scheduled,
        exact: result.exact,
        error: result.failed > 0
            ? '${result.failed} alerts could not be booked'
            : null,
      );
      await Store.saveStatus(st);
      _log.i(
        'Refresh ($reason): ${result.scheduled} alerts, exact=${result.exact}',
      );
      return st;
    } catch (e, st) {
      _log.e('Refresh failed', error: e, stackTrace: st);
      error = e.toString();
      final prev = await Store.loadStatus();
      final status = RefreshStatus(
        lastRefresh: DateTime.now(),
        reason: reason,
        scheduledThrough: prev.scheduledThrough,
        alertCount: prev.alertCount,
        exact: prev.exact,
        error: error,
      );
      await Store.saveStatus(status);
      return status;
    }
  }

  static Future<AppSettings> _updateLocation(AppSettings s) async {
    final fix = await LocationService.currentFix();
    if (fix == null) return s;
    final moved =
        !s.hasLocation ||
        LocationService.distanceKm(
              s.latitude!,
              s.longitude!,
              fix.lat,
              fix.lng,
            ) >
            cityLookupKm;
    var city = s.city;
    if (moved || city.isEmpty) {
      city =
          await LocationService.cityName(fix.lat, fix.lng) ??
          (moved ? _coordsLabel(fix.lat, fix.lng) : city);
    }
    final next = s.copyWith(latitude: fix.lat, longitude: fix.lng, city: city);
    await Store.saveSettings(next);
    return next;
  }

  static String _coordsLabel(double lat, double lng) =>
      '${lat.toStringAsFixed(2)}°, ${lng.toStringAsFixed(2)}°';
}
