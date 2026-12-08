import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import 'screens/qibla_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/times_screen.dart';
import 'screens/today_screen.dart';

/// Main tabs with the version-2 bottom bar. Recalculates times and rebooks alerts
/// when the app opens and when it returns to the foreground after a while.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  int _index = 0;
  DateTime _lastRefresh = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh('app opened'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(permissionsProvider);
      // At most one location read and rebook per 30 minutes of app switching.
      if (DateTime.now().difference(_lastRefresh) >
          const Duration(minutes: 30)) {
        _refresh('app resumed');
      }
    }
  }

  void _refresh(String reason) {
    _lastRefresh = DateTime.now();
    ref.read(refreshProvider.notifier).run(reason);
  }

  static const _pages = [
    TodayScreen(),
    TimesScreen(),
    QiblaScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          // Hidden tabs keep their state but stop their timers and sensors.
          for (var i = 0; i < _pages.length; i++)
            TickerMode(enabled: i == _index, child: _pages[i]),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        enableFeedback: true,
        backgroundColor: cs.onSecondaryFixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        showUnselectedLabels: false,
        showSelectedLabels: false,
        selectedIconTheme: const IconThemeData(size: 34),
        unselectedIconTheme: const IconThemeData(size: 24),
        selectedItemColor: cs.primaryFixedDim,
        unselectedItemColor: cs.tertiary,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.timer),
            label: 'Salah Times',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Qibla'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
