import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'services/notification_scheduler.dart';
import 'services/store.dart';
import 'state/providers.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // One-time setup. Permission prompts happen in onboarding, not here.
  await initializeDateFormatting();
  await NotificationScheduler.init();
  final settings = await Store.loadSettings();
  final status = await Store.loadStatus();
  runApp(
    ProviderScope(
      overrides: [
        initialSettingsProvider.overrideWithValue(settings),
        initialStatusProvider.overrideWithValue(status),
      ],
      child: const IbadahApp(),
    ),
  );
}

class IbadahApp extends ConsumerWidget {
  const IbadahApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: ref.watch(stringsProvider).appName,
      debugShowCheckedModeBanner: false,
      themeMode: toThemeMode(s.themeMode),
      theme: buildTheme(s.colorName, Brightness.light),
      darkTheme: buildTheme(s.colorName, Brightness.dark),
      themeAnimationDuration: const Duration(milliseconds: 400),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: s.onboarded
            ? const Shell(key: ValueKey('shell'))
            : const OnboardingScreen(key: ValueKey('onboarding')),
      ),
    );
  }
}
