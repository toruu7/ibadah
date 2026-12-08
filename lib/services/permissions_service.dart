import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import 'notification_scheduler.dart';

enum PermState { granted, denied, permanentlyDenied }

PermState _map(PermissionStatus s) {
  if (s.isGranted || s.isLimited || s.isProvisional) return PermState.granted;
  if (s.isPermanentlyDenied || s.isRestricted) {
    return PermState.permanentlyDenied;
  }
  return PermState.denied;
}

class PermissionSnapshot {
  const PermissionSnapshot({
    required this.notifications,
    required this.exactAlarms,
    required this.batteryUnrestricted,
    required this.location,
  });

  final PermState notifications;
  final PermState exactAlarms;
  final PermState batteryUnrestricted;
  final PermState location;

  bool get alertsBlocked => notifications != PermState.granted;
  bool get alertsMayBeLate =>
      exactAlarms != PermState.granted ||
      batteryUnrestricted != PermState.granted;
}

/// Checks and requests the permissions alerts depend on. Never schedules anything.
class PermissionsService {
  static Future<PermissionSnapshot> snapshot() async {
    Future<PermState> s(Permission p) async {
      try {
        return _map(await p.status);
      } catch (_) {
        return PermState.granted; // not applicable on this Android version
      }
    }

    return PermissionSnapshot(
      notifications: await s(Permission.notification),
      // Ask the alarm service itself. permission_handler only looks at
      // SCHEDULE_EXACT_ALARM, which this app declares for Android 12 only; on 13+
      // exact alarms come from USE_EXACT_ALARM and it would wrongly say "denied".
      exactAlarms: await NotificationScheduler.canScheduleExact()
          ? PermState.granted
          : PermState.denied,
      batteryUnrestricted: await s(Permission.ignoreBatteryOptimizations),
      location: await s(Permission.locationWhenInUse),
    );
  }

  /// Asks for notification permission, or opens app settings if it was blocked.
  static Future<bool> requestNotifications() async {
    final st = await Permission.notification.status;
    if (st.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }
    return (await Permission.notification.request()).isGranted;
  }

  /// Opens the system "Alarms & reminders" screen (only needed on Android 12/12L;
  /// newer versions grant exact alarms to this app automatically).
  static Future<bool> requestExactAlarms() async {
    if (await NotificationScheduler.canScheduleExact()) return true;
    await NotificationScheduler.requestExact();
    return NotificationScheduler.canScheduleExact();
  }

  /// Shows the system dialog to exempt the app from battery optimisation.
  static Future<bool> requestBatteryExemption() async =>
      (await Permission.ignoreBatteryOptimizations.request()).isGranted;

  static Future<bool> requestLocation() async {
    final st = await Permission.locationWhenInUse.status;
    if (st.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }
    return (await Permission.locationWhenInUse.request()).isGranted;
  }

  static Future<void> openSettings() => openAppSettings();

  /// Phone-maker specific instructions for keeping background alarms alive.
  static Future<void> openDontKillMyApp() => launchUrl(
    Uri.parse('https://dontkillmyapp.com/'),
    mode: LaunchMode.externalApplication,
  );
}
