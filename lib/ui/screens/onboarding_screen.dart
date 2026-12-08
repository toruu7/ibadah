import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings.dart';
import '../../services/location_service.dart';
import '../../services/permissions_service.dart';
import '../../services/store.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import 'city_picker.dart';

/// First-run flow: location, then each permission alerts depend on, explained in
/// plain words. Every step can be skipped and fixed later in Settings.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { welcome, location, notifications, exactAlarms, battery, done }

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _Step _step = _Step.welcome;
  bool _busy = false;
  String? _note;

  Future<void> _next() async {
    var i = _step.index + 1;
    // Skip permission steps that are already granted.
    final perms = await PermissionsService.snapshot();
    while (i < _Step.values.length) {
      final s = _Step.values[i];
      if (s == _Step.exactAlarms && perms.exactAlarms == PermState.granted) {
        i++;
      } else if (s == _Step.notifications &&
          perms.notifications == PermState.granted) {
        i++;
      } else if (s == _Step.battery &&
          perms.batteryUnrestricted == PermState.granted) {
        i++;
      } else {
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _step = _Step.values[i.clamp(0, _Step.values.length - 1)];
      _note = null;
    });
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useMyLocation() => _run(() async {
    final ok = await PermissionsService.requestLocation();
    if (!ok) {
      setState(
        () => _note = 'Location was not allowed. Choose a city instead.',
      );
      return;
    }
    final fix = await LocationService.currentFix();
    if (fix == null) {
      setState(
        () => _note =
            'Could not get a location. Turn on location or choose a city.',
      );
      return;
    }
    final city =
        await LocationService.cityName(fix.lat, fix.lng) ??
        '${fix.lat.toStringAsFixed(2)}°, ${fix.lng.toStringAsFixed(2)}°';
    final s = ref.read(settingsProvider);
    await ref
        .read(settingsProvider.notifier)
        .update(
          s.copyWith(
            locationMode: LocationMode.auto,
            latitude: fix.lat,
            longitude: fix.lng,
            city: city,
          ),
          reschedule: false,
        );
    await _next();
  });

  Future<void> _finish() async {
    final s = ref.read(settingsProvider).copyWith(onboarded: true);
    await Store.saveSettings(s);
    await ref.read(settingsProvider.notifier).update(s, reschedule: false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = ref.watch(settingsProvider);

    final (
      IconData icon,
      String title,
      String body,
      List<Widget> actions,
    ) = switch (_step) {
      _Step.welcome => (
        CupertinoIcons.moon_stars_fill,
        'Assalamu alaikum',
        'Ibadah shows prayer times for where you are and alerts you when each '
            'prayer begins, even when the app is closed.\n\nA few quick steps make '
            'sure the alerts arrive on time.',
        [_primary('Get started', _next)],
      ),
      _Step.location => (
        CupertinoIcons.location_fill,
        'Where are you?',
        'Prayer times depend on your location. Ibadah reads it only while the app '
            'is open, never in the background.',
        [
          _primary('Use my location', _useMyLocation),
          _secondary('Choose a city', () {
            Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => CityPicker(
                  onPicked: () {
                    Navigator.of(context).pop();
                    _next();
                  },
                ),
              ),
            );
          }),
        ],
      ),
      _Step.notifications => (
        CupertinoIcons.bell_fill,
        'Allow notifications',
        'Needed to alert you at each prayer time. You choose which prayers in '
            'Settings.',
        [
          _primary(
            'Allow notifications',
            () => _run(() async {
              await PermissionsService.requestNotifications();
              await _next();
            }),
          ),
          _secondary('Not now', _next),
        ],
      ),
      _Step.exactAlarms => (
        CupertinoIcons.alarm_fill,
        'Allow exact alarms',
        'Android needs this so alerts fire at the exact minute. On the next '
            'screen, turn on "Allow setting alarms and reminders", then come back.',
        [
          _primary(
            'Open setting',
            () => _run(() async {
              await PermissionsService.requestExactAlarms();
              await _next();
            }),
          ),
          _secondary('Not now', _next),
        ],
      ),
      _Step.battery => (
        CupertinoIcons.battery_100,
        'Keep alerts running',
        'Battery saving can delay or drop alerts, especially on Xiaomi, Oppo, '
            'Vivo and Samsung phones. Allow Ibadah to run without battery '
            'restrictions.',
        [
          _primary(
            'Allow',
            () => _run(() async {
              await PermissionsService.requestBatteryExemption();
              await _next();
            }),
          ),
          _secondary('Not now', _next),
        ],
      ),
      _Step.done => (
        CupertinoIcons.checkmark_seal_fill,
        'All set',
        s.hasLocation
            ? 'Prayer times for ${s.city} are ready. Opening the app now and then '
                  'keeps the next few weeks of alerts booked.'
            : 'You can set your location any time in Settings.',
        [_primary('Start', _finish)],
      ),
    };

    final steps = _Step.values.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < steps; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= _step.index - 1 || _step == _Step.done
                              ? cs.primary
                              : cs.outlineVariant.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0.06, 0),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(_step),
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          icon,
                          size: 36,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 32,
                          height: 1.1,
                          letterSpacing: -0.6,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        body,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.45,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      if (_note != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _note!,
                          style: TextStyle(fontSize: 15, color: cs.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: CupertinoActivityIndicator(),
                ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }

  Widget _primary(String label, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return Pressable(
      onTap: _busy ? null : onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: cs.onPrimary,
          ),
        ),
      ),
    );
  }

  Widget _secondary(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: CupertinoButton(
        onPressed: _busy ? null : onTap,
        child: Text(label, style: const TextStyle(fontSize: 17)),
      ),
    );
  }
}
