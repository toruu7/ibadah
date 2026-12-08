import 'dart:convert';

import 'prayer.dart';

enum LocationMode { auto, manual }

enum AppThemeMode { system, light, dark }

enum AppLanguage { system, en, bn }

/// How an alert gets the user's attention.
enum AlertStyle { sound, vibrate, silent }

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
    this.styles = const {},
    this.adjust = const {},
    this.reminderMinutes = 0,
    this.suhoorMinutes = 45,
    this.hijriOffset = 0,
    this.language = AppLanguage.system,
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

  /// Sound, vibrate or silent per prayer. Missing means sound.
  final Map<Prayer, AlertStyle> styles;

  /// Minutes added to each calculated time (negative = earlier). Missing means 0.
  final Map<Prayer, int> adjust;

  /// Minutes before each prayer to send a reminder. 0 means no reminder.
  final int reminderMinutes;

  /// In Ramadan, a wake-up alert this many minutes before Fajr. 0 means off.
  final int suhoorMinutes;

  /// Days added to the calculated Hijri date, to match local moon sighting.
  final int hijriOffset;
  final AppLanguage language;
  final AppThemeMode themeMode;
  final String colorName;

  static const reminderChoices = [0, 5, 10, 15, 20, 30];
  static const suhoorChoices = [0, 30, 45, 60, 90];
  static const hijriOffsetRange = 2;
  static const maxAdjust = 30;

  /// Prayers whose time can be adjusted. Qiyam follows Maghrib and Fajr.
  static const adjustable = [
    Prayer.fajr,
    Prayer.sunrise,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  bool get hasLocation => latitude != null && longitude != null;

  bool isEnabled(Prayer p) => enabled[p] ?? false;
  AlertStyle styleOf(Prayer p) => styles[p] ?? AlertStyle.sound;
  int adjustOf(Prayer p) => adjust[p] ?? 0;

  AppSettings copyWith({
    bool? onboarded,
    LocationMode? locationMode,
    double? latitude,
    double? longitude,
    String? city,
    Map<Prayer, bool>? enabled,
    Map<Prayer, AlertStyle>? styles,
    Map<Prayer, int>? adjust,
    int? reminderMinutes,
    int? suhoorMinutes,
    int? hijriOffset,
    AppLanguage? language,
    AppThemeMode? themeMode,
    String? colorName,
  }) => AppSettings(
    onboarded: onboarded ?? this.onboarded,
    locationMode: locationMode ?? this.locationMode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    city: city ?? this.city,
    enabled: enabled ?? this.enabled,
    styles: styles ?? this.styles,
    adjust: adjust ?? this.adjust,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    suhoorMinutes: suhoorMinutes ?? this.suhoorMinutes,
    hijriOffset: hijriOffset ?? this.hijriOffset,
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    colorName: colorName ?? this.colorName,
  );

  AppSettings withPrayerEnabled(Prayer p, bool on) =>
      copyWith(enabled: {...enabled, p: on});

  AppSettings withStyle(Prayer p, AlertStyle s) =>
      copyWith(styles: {...styles, p: s});

  AppSettings withAdjust(Prayer p, int minutes) {
    final m = minutes.clamp(-maxAdjust, maxAdjust);
    return copyWith(adjust: {...adjust, p: m}..removeWhere((_, v) => v == 0));
  }

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'locationMode': locationMode.name,
    'latitude': latitude,
    'longitude': longitude,
    'city': city,
    'enabled': {for (final e in enabled.entries) e.key.name: e.value},
    'styles': {for (final e in styles.entries) e.key.name: e.value.name},
    'adjust': {for (final e in adjust.entries) e.key.name: e.value},
    'reminderMinutes': reminderMinutes,
    'suhoorMinutes': suhoorMinutes,
    'hijriOffset': hijriOffset,
    'language': language.name,
    'themeMode': themeMode.name,
    'colorName': colorName,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    Map<String, dynamic> map(String k) =>
        (j[k] as Map?)?.cast<String, dynamic>() ?? {};
    final rawEnabled = map('enabled');
    final rawStyles = map('styles');
    final rawAdjust = map('adjust');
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
      styles: {
        for (final p in Prayer.values)
          p: ?AlertStyle.values.asNameMap()[rawStyles[p.name]],
      },
      adjust: {
        for (final p in adjustable)
          if ((rawAdjust[p.name] as num?)?.toInt() case final m? when m != 0)
            p: m.clamp(-maxAdjust, maxAdjust),
      },
      reminderMinutes: j['reminderMinutes'] as int? ?? 0,
      suhoorMinutes: j['suhoorMinutes'] as int? ?? d.suhoorMinutes,
      hijriOffset: ((j['hijriOffset'] as int?) ?? 0).clamp(
        -hijriOffsetRange,
        hijriOffsetRange,
      ),
      language:
          AppLanguage.values.asNameMap()[j['language']] ?? AppLanguage.system,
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
