import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ibadah/core/prayer.dart';
import 'package:ibadah/core/settings.dart';
import 'package:ibadah/services/hadith_service.dart';
import 'package:ibadah/services/permissions_service.dart';
import 'package:ibadah/state/providers.dart';
import 'package:ibadah/ui/screens/adjust_screen.dart';
import 'package:ibadah/ui/screens/settings_screen.dart';
import 'package:ibadah/ui/screens/timetable_screen.dart';
import 'package:ibadah/ui/screens/times_screen.dart';
import 'package:ibadah/ui/screens/today_screen.dart';
import 'package:ibadah/ui/theme.dart';
import 'package:ibadah/ui/widgets/ramadan_card.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Renders each screen at a phone size in both languages and fails on any
/// exception, including layout overflows.
void main() {
  setUpAll(() => initializeDateFormatting());

  const ok = PermissionSnapshot(
    notifications: PermState.granted,
    exactAlarms: PermState.granted,
    batteryUnrestricted: PermState.granted,
    location: PermState.granted,
  );

  final screens = <String, Widget>{
    'today': const TodayScreen(),
    'times': const TimesScreen(),
    'settings': const SettingsScreen(),
    'adjust': const AdjustScreen(),
    'timetable': const TimetableScreen(),
    'ramadan card': const Scaffold(body: RamadanCard(day: 12)),
  };

  for (final lang in [AppLanguage.en, AppLanguage.bn]) {
    for (final e in screens.entries) {
      testWidgets('${e.key} renders in ${lang.name}', (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        final s = const AppSettings(
          onboarded: true,
          latitude: 23.81,
          longitude: 90.41,
          city: 'Dhaka, Bangladesh',
        )
            .copyWith(language: lang, reminderMinutes: 10, hijriOffset: -1)
            .withStyle(Prayer.asr, AlertStyle.vibrate)
            .withAdjust(Prayer.fajr, -3);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialSettingsProvider.overrideWithValue(s),
              permissionsProvider.overrideWith((_) async => ok),
              dateProvider.overrideWith((_) {
                final n = DateTime.now();
                return Stream.value(DateTime(n.year, n.month, n.day));
              }),
              hadithProvider.overrideWith(
                (_) async => const Hadith(1, 'Actions are by intentions.', 'Nawawi'),
              ),
            ],
            child: MaterialApp(
              theme: buildTheme('Purple', Brightness.dark),
              home: e.value,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        // SecondTicker timers: unmount to cancel them.
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
