import 'dart:convert';

import 'prayer.dart';

enum LocationMode { auto, manual }

enum AppThemeMode { system, light, dark }

/// Everything the user can change, plus the saved location.
///
/// Stored as one JSON string so background code can read it without any UI.
class AppSettings {
  const AppSettings({
    this.onboarded = false,
    this.locationMode = LocationMode.auto,
    this.latitude,
    this.longitude,
    this.city = '',
    this.enabled = const {
      Prayer.fajr: true,
      Prayer.dhuhr: true,
      Prayer.asr: true,
      Prayer.maghrib: true,
      Prayer.isha: true,
      Prayer.sunrise: false,
      Prayer.qiyam: false,
    },
    this.reminderMinutes = 0,
    this.themeMode = AppThemeMode.system,
    this.colorName = 'Purple',
  });

  final bool onboarded;
  final LocationMode locationMode;
  final double? latitude;
  final double? longitude;
  final String city;

  /// Which alerts are on. Sunrise and Qiyam are off by default.
  final Map<Prayer, bool> enabled;

  /// Minutes before each prayer to send a reminder. 0 means no reminder.
  final int reminderMinutes;
  final AppThemeMode themeMode;
  final String colorName;

  static const reminderChoices = [0, 5, 10, 15, 20, 30];

  bool get hasLocation => latitude != null && longitude != null;

  bool isEnabled(Prayer p) => enabled[p] ?? false;

  AppSettings copyWith({
    bool? onboarded,
    LocationMode? locationMode,
    double? latitude,
    double? longitude,
    String? city,
    Map<Prayer, bool>? enabled,
    int? reminderMinutes,
    AppThemeMode? themeMode,
    String? colorName,
  }) => AppSettings(
    onboarded: onboarded ?? this.onboarded,
    locationMode: locationMode ?? this.locationMode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    city: city ?? this.city,
    enabled: enabled ?? this.enabled,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    themeMode: themeMode ?? this.themeMode,
    colorName: colorName ?? this.colorName,
  );

  AppSettings withPrayerEnabled(Prayer p, bool on) =>
      copyWith(enabled: {...enabled, p: on});

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'locationMode': locationMode.name,
    'latitude': latitude,
    'longitude': longitude,
    'city': city,
    'enabled': {for (final e in enabled.entries) e.key.name: e.value},
    'reminderMinutes': reminderMinutes,
    'themeMode': themeMode.name,
    'colorName': colorName,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    final rawEnabled = (j['enabled'] as Map?)?.cast<String, dynamic>() ?? {};
    return AppSettings(
      onboarded: j['onboarded'] as bool? ?? false,
      locationMode:
          LocationMode.values.asNameMap()[j['locationMode']] ??
          LocationMode.auto,
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      city: j['city'] as String? ?? '',
      enabled: {
        for (final p in Prayer.values)
          p: rawEnabled[p.name] as bool? ?? d.isEnabled(p),
      },
      reminderMinutes: j['reminderMinutes'] as int? ?? 0,
      themeMode:
          AppThemeMode.values.asNameMap()[j['themeMode']] ??
          AppThemeMode.system,
      colorName: j['colorName'] as String? ?? 'Purple',
    );
  }

  String encode() => jsonEncode(toJson());

  static AppSettings decode(String? s) {
    if (s == null || s.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }
}
