import 'package:shared_preferences/shared_preferences.dart';

import '../core/settings.dart';

/// What the last refresh did, shown on the status line and diagnostics screen.
class RefreshStatus {
  const RefreshStatus({
    this.lastRefresh,
    this.reason = '',
    this.scheduledThrough,
    this.alertCount = 0,
    this.exact = true,
    this.error,
  });

  final DateTime? lastRefresh;
  final String reason;

  /// Time of the last booked alert.
  final DateTime? scheduledThrough;
  final int alertCount;

  /// False when the system refused exact alarms and alerts may arrive late.
  final bool exact;
  final String? error;
}

/// Reads and writes settings and refresh status. Usable from any isolate.
class Store {
  static const _settingsKey = 'settings_v3';
  static const _lastRefresh = 'status_last_refresh';
  static const _reason = 'status_reason';
  static const _through = 'status_scheduled_through';
  static const _count = 'status_alert_count';
  static const _exact = 'status_exact';
  static const _error = 'status_error';

  static Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  static Future<AppSettings> loadSettings() async {
    final p = await _p;
    return AppSettings.decode(p.getString(_settingsKey));
  }

  static Future<void> saveSettings(AppSettings s) async {
    final p = await _p;
    await p.setString(_settingsKey, s.encode());
  }

  static Future<RefreshStatus> loadStatus() async {
    final p = await _p;
    DateTime? ms(String k) {
      final v = p.getInt(k);
      return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
    }

    return RefreshStatus(
      lastRefresh: ms(_lastRefresh),
      reason: p.getString(_reason) ?? '',
      scheduledThrough: ms(_through),
      alertCount: p.getInt(_count) ?? 0,
      exact: p.getBool(_exact) ?? true,
      error: p.getString(_error),
    );
  }

  static Future<void> saveStatus(RefreshStatus s) async {
    final p = await _p;
    await p.setInt(
      _lastRefresh,
      (s.lastRefresh ?? DateTime.now()).millisecondsSinceEpoch,
    );
    await p.setString(_reason, s.reason);
    if (s.scheduledThrough != null) {
      await p.setInt(_through, s.scheduledThrough!.millisecondsSinceEpoch);
    } else {
      await p.remove(_through);
    }
    await p.setInt(_count, s.alertCount);
    await p.setBool(_exact, s.exact);
    if (s.error != null) {
      await p.setString(_error, s.error!);
    } else {
      await p.remove(_error);
    }
  }

  static Future<String?> getString(String k) async => (await _p).getString(k);
  static Future<void> setString(String k, String v) async =>
      (await _p).setString(k, v);
}
