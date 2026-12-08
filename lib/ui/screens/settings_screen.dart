import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/prayer.dart';
import '../../core/settings.dart';
import '../../services/permissions_service.dart';
import '../../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'city_picker.dart';
import 'diagnostics_screen.dart';

/// Version-2 settings style (label left, dropdown or switch right), grouped into
/// cards: Alerts, Location, Reliability, Appearance.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final perms = ref.watch(permissionsProvider).valueOrNull;
    final refresh = ref.watch(refreshProvider);
    final cs = Theme.of(context).colorScheme;

    Widget toggle(Prayer p, {String? subtitle}) => ListRow(
      title: p.label,
      subtitle: subtitle,
      trailing: AppSwitch(
        value: s.isEnabled(p),
        onChanged: (v) => ctrl.update(s.withPrayerEnabled(p, v)),
      ),
    );

    Widget permRow(
      String title,
      String why,
      IconData icon,
      PermState? state,
      Future<void> Function() fix,
    ) {
      final ok = state == PermState.granted;
      return ListRow(
        leading: icon,
        title: title,
        subtitle: ok ? 'Allowed' : why,
        trailing: state == null
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : ok
            ? Icon(Icons.check_circle, color: Colors.green.shade600)
            : FilledButton.tonal(
                onPressed: () async {
                  await fix();
                  ref.invalidate(permissionsProvider);
                  ref
                      .read(refreshProvider.notifier)
                      .run('permission changed', useGps: false);
                },
                child: const Text('Allow'),
              ),
      );
    }

    return AppPage(
      title: 'Settings',
      children: [
        InsetSection(
          header: 'Prayer alerts',
          children: [
            for (final p in Prayer.obligatory) toggle(p),
            toggle(Prayer.sunrise, subtitle: 'End of Fajr time'),
            toggle(Prayer.qiyam, subtitle: 'Last third of the night'),
            ListRow(
              title: 'Reminder before prayer',
              trailing: _Dropdown<int>(
                value: s.reminderMinutes,
                options: AppSettings.reminderChoices,
                label: (m) => m == 0 ? 'Off' : '$m min',
                onChanged: (m) => ctrl.update(s.copyWith(reminderMinutes: m)),
              ),
            ),
          ],
        ),
        InsetSection(
          header: 'Location',
          footer: s.locationMode == LocationMode.auto
              ? 'Your location is read only while the app is open, never in '
                    'the background.'
              : 'Times are calculated for the chosen city.',
          children: [
            ListRow(
              title: 'Use my location',
              trailing: AppSwitch(
                value: s.locationMode == LocationMode.auto,
                onChanged: (v) async {
                  if (v) {
                    final ok = await PermissionsService.requestLocation();
                    if (!ok) return;
                    await ctrl.update(
                      s.copyWith(locationMode: LocationMode.auto),
                      reschedule: false,
                    );
                    ref.read(refreshProvider.notifier).run('location mode');
                  } else {
                    await ctrl.update(
                      s.copyWith(locationMode: LocationMode.manual),
                      reschedule: false,
                    );
                  }
                },
              ),
            ),
            ListRow(
              title: s.locationMode == LocationMode.auto
                  ? 'Current place'
                  : 'City',
              subtitle: s.city.isEmpty ? 'Not set' : s.city,
              onTap: s.locationMode == LocationMode.manual
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CityPicker()),
                    )
                  : null,
              trailing: s.locationMode == LocationMode.auto
                  ? (refresh.running
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            tooltip: 'Update location',
                            onPressed: () => ref
                                .read(refreshProvider.notifier)
                                .run('manual refresh'),
                            icon: const Icon(Icons.refresh),
                          ))
                  : null,
            ),
          ],
        ),
        InsetSection(
          header: 'Reliability',
          footer:
              'Some phones (Xiaomi, Oppo, Vivo, Samsung and others) stop '
              'alerts to save battery. Force-stopping the app also cancels them; '
              'opening the app books them again.',
          children: [
            permRow(
              'Notifications',
              'Needed to show any alert.',
              Icons.notifications,
              perms?.notifications,
              PermissionsService.requestNotifications,
            ),
            permRow(
              'Exact alarms',
              'Without this, alerts can be minutes late.',
              Icons.alarm,
              perms?.exactAlarms,
              PermissionsService.requestExactAlarms,
            ),
            permRow(
              'Unrestricted battery',
              'Stops the system from delaying or dropping alerts.',
              Icons.battery_full,
              perms?.batteryUnrestricted,
              PermissionsService.requestBatteryExemption,
            ),
            ListRow(
              leading: Icons.help_outline,
              title: 'Instructions for my phone',
              subtitle: 'dontkillmyapp.com',
              onTap: PermissionsService.openDontKillMyApp,
            ),
            ListRow(
              leading: Icons.monitor_heart_outlined,
              title: 'Alert status',
              subtitle: refresh.status.scheduledThrough == null
                  ? 'No alerts booked'
                  : '${refresh.status.alertCount} alerts booked until '
                        '${DateFormat('d MMM').format(refresh.status.scheduledThrough!)}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DiagnosticsScreen()),
              ),
            ),
          ],
        ),
        InsetSection(
          header: 'Appearance',
          children: [
            ListRow(
              title: 'Theme Mode',
              trailing: _Dropdown<AppThemeMode>(
                value: s.themeMode,
                options: AppThemeMode.values,
                label: (m) => switch (m) {
                  AppThemeMode.system => 'System',
                  AppThemeMode.light => 'Light',
                  AppThemeMode.dark => 'Dark',
                },
                onChanged: (m) =>
                    ctrl.update(s.copyWith(themeMode: m), reschedule: false),
              ),
            ),
            ListRow(
              title: 'Color Scheme',
              trailing: _Dropdown<String>(
                value: s.colorName,
                options: seedColors.keys.toList(),
                label: (n) => n,
                onChanged: (n) =>
                    ctrl.update(s.copyWith(colorName: n), reschedule: false),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Ibadah 3.0.0 · Muslim World League, Shafi Asr · Hadith: Forty '
            'Hadith of an-Nawawi (fawazahmed0/hadith-api, public domain)',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.options,
    required this.label,
    required this.onChanged,
  });

  final T value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<T>(
      value: value,
      enableFeedback: true,
      underline: const SizedBox.shrink(),
      borderRadius: BorderRadius.circular(8),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
      items: [
        for (final o in options)
          DropdownMenuItem(
            value: o,
            child: Text(label(o), style: const TextStyle(fontSize: 16)),
          ),
      ],
    );
  }
}
