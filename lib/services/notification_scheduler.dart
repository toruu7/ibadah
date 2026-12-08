import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/planner.dart';

class ApplyResult {
  const ApplyResult(this.scheduled, this.failed, this.exact);
  final int scheduled;
  final int failed;
  final bool exact;
}

/// Books planned alerts with Android's alarm service through
/// flutter_local_notifications, and owns the notification channels.
///
/// Every alert is a one-time alarm at an absolute UTC instant. Nothing repeats, so
/// alerts never drift from the calculated prayer times.
class NotificationScheduler {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static final _log = Logger();
  static Future<void>? _init;

  static const prayerChannel = AndroidNotificationChannel(
    'prayer_alerts',
    'Prayer times',
    description: 'An alert when each prayer time begins',
    importance: Importance.max,
  );
  static const reminderChannel = AndroidNotificationChannel(
    'prayer_reminders',
    'Prayer reminders',
    description: 'A reminder some minutes before each prayer',
    importance: Importance.high,
  );
  static const statusChannel = AndroidNotificationChannel(
    'app_status',
    'App status',
    description: 'Messages about keeping alerts running',
    importance: Importance.defaultImportance,
  );

  static const _icon = 'ic_stat_prayer';

  /// Initialises once per process. Safe to call many times.
  static Future<void> init() => _init ??= _doInit();

  static Future<void> _doInit() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
    );
    final android = _android;
    if (android != null) {
      for (final c in [prayerChannel, reminderChannel, statusChannel]) {
        await android.createNotificationChannel(c);
      }
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Opens the system screen where the user allows exact alarms (Android 12/12L).
  static Future<void> requestExact() async {
    await init();
    await _android?.requestExactAlarmsPermission();
  }

  static Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? true;

  static NotificationDetails _details(AlertKind kind) {
    final c = switch (kind) {
      AlertKind.onTime => prayerChannel,
      AlertKind.reminder => reminderChannel,
      AlertKind.renewal => statusChannel,
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        c.id,
        c.name,
        channelDescription: c.description,
        importance: c.importance,
        priority: kind == AlertKind.renewal
            ? Priority.defaultPriority
            : Priority.high,
        category: kind == AlertKind.renewal
            ? AndroidNotificationCategory.reminder
            : AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        icon: _icon,
        autoCancel: true,
      ),
    );
  }

  /// Makes the booked alerts match [plan] with as little work as possible:
  /// alerts already booked with the same time and text are left alone, new or
  /// changed ones are booked, and ones no longer planned are cancelled. A typical
  /// app open therefore touches only the few alerts added at the far end of the
  /// window instead of rebooking ~150 alarms.
  static Future<ApplyResult> apply(List<PlannedAlert> plan) async {
    await init();
    final exact = await canScheduleExact();
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final prefs = await SharedPreferences.getInstance();
    final booked = _decode(prefs.getString(_bookedKey));
    final pendingIds = {
      for (final p in await _plugin.pendingNotificationRequests()) p.id,
    };
    final wanted = {for (final a in plan) a.id};

    for (final id in pendingIds) {
      final ours =
          id >= AlertPlanner.firstPrayerId || id == AlertPlanner.renewalId;
      if (ours && !wanted.contains(id)) {
        await _plugin.cancel(id: id);
      }
    }

    final nowBooked = <String, String>{};
    var failed = 0;
    for (final a in plan) {
      final sig = _sig(a, exact);
      final key = '${a.id}';
      if (pendingIds.contains(a.id) && booked[key] == sig) {
        nowBooked[key] = sig;
        continue;
      }
      try {
        await _plugin.zonedSchedule(
          id: a.id,
          title: a.title,
          body: a.body,
          scheduledDate: tz.TZDateTime.from(a.at.toUtc(), tz.UTC),
          notificationDetails: _details(a.kind),
          androidScheduleMode: mode,
          payload: a.prayer?.name,
        );
        nowBooked[key] = sig;
      } catch (e) {
        failed++;
        _log.e('Could not book alert ${a.id}: $e');
      }
    }
    await prefs.setString(_bookedKey, jsonEncode(nowBooked));
    return ApplyResult(plan.length - failed, failed, exact);
  }

  static const _bookedKey = 'scheduler_booked_v1';

  static String _sig(PlannedAlert a, bool exact) =>
      '${exact ? 'E' : 'I'}|${a.at.millisecondsSinceEpoch}|${a.title}|${a.body}';

  static Map<String, String> _decode(String? raw) {
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).cast<String, String>();
    } catch (_) {
      return {};
    }
  }

  static Future<List<PendingNotificationRequest>> pending() async {
    await init();
    final list = await _plugin.pendingNotificationRequests();
    return list..sort((a, b) => a.id.compareTo(b.id));
  }

  /// Shows a notification now through the prayer channel.
  static Future<void> testNow() async {
    await init();
    await _plugin.show(
      id: AlertPlanner.testNowId,
      title: 'Test alert',
      body: 'Prayer alerts will look and sound like this.',
      notificationDetails: _details(AlertKind.onTime),
    );
  }

  /// Books a test alert one minute from now using the same path as prayer alerts.
  static Future<DateTime> testInOneMinute() async {
    await init();
    final at = DateTime.now().toUtc().add(const Duration(minutes: 1));
    final exact = await canScheduleExact();
    await _plugin.zonedSchedule(
      id: AlertPlanner.testScheduledId,
      title: 'Scheduled test alert',
      body: 'If you see this, scheduled alerts are working.',
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details(AlertKind.onTime),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return at.toLocal();
  }
}
