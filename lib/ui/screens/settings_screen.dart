import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/prayer.dart';
import '../../core/settings.dart';
import '../../services/format.dart';
import '../../services/permissions_service.dart';
import '../../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'adjust_screen.dart';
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
    final l = ref.watch(stringsProvider);

    Widget toggle(Prayer p, {String? subtitle}) {
      final on = s.isEnabled(p);
      final style = s.styleOf(p);
      return ListRow(
        title: l.prayer(p),
        subtitle: [?subtitle, if (on && style != AlertStyle.sound) l.style(style)]
            .join(' · ')
            .nullIfEmpty,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (on)
              PopupMenuButton<AlertStyle>(
                tooltip: l.style(style),
                initialValue: style,
                icon: Icon(_styleIcon(style), size: 20, color: cs.tertiary),
                onSelected: (v) => ctrl.update(s.withStyle(p, v)),
                itemBuilder: (_) => [
                  for (final v in AlertStyle.values)
                    PopupMenuItem(
                      value: v,
                      child: Row(
                        children: [
                          Icon(_styleIcon(v), size: 20),
                          const SizedBox(width: 12),
                          Text(l.style(v)),
                        ],
                      ),
                    ),
                ],
              ),
            AppSwitch(
              value: on,
              onChanged: (v) => ctrl.update(s.withPrayerEnabled(p, v)),
            ),
          ],
        ),
      );
    }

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
        subtitle: ok ? l.allowed : why,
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
                child: Text(l.allow),
              ),
      );
    }

    return AppPage(
      title: l.settings,
      children: [
        InsetSection(
          header: l.prayerAlerts,
          children: [
            for (final p in Prayer.obligatory) toggle(p),
            toggle(Prayer.sunrise, subtitle: l.endOfFajr),
            toggle(Prayer.qiyam, subtitle: l.lastThirdOfNight),
            ListRow(
              title: l.reminderBefore,
              trailing: _Dropdown<int>(
                value: s.reminderMinutes,
                options: AppSettings.reminderChoices,
                label: (m) => m == 0 ? l.off : l.minutes(m),
                onChanged: (m) => ctrl.update(s.copyWith(reminderMinutes: m)),
              ),
            ),
          ],
        ),
        InsetSection(
          header: l.ramadanSection,
          footer: l.suhoorAlarmHelp,
          children: [
            ListRow(
              title: l.suhoorAlarm,
              trailing: _Dropdown<int>(
                value: s.suhoorMinutes,
                options: AppSettings.suhoorChoices,
                label: (m) => m == 0 ? l.off : l.minutes(m),
                onChanged: (m) => ctrl.update(s.copyWith(suhoorMinutes: m)),
              ),
            ),
          ],
        ),
        InsetSection(
          header: l.timesSection,
          footer: l.hijriAdjustHelp,
          children: [
            ListRow(
              title: l.adjustTimes,
              subtitle: s.adjust.isEmpty
                  ? null
                  : [
                      for (final e in s.adjust.entries)
                        '${l.prayer(e.key)} ${e.value > 0 ? '+' : '−'}'
                            '${l.minutes(e.value.abs())}',
                    ].join(', '),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdjustScreen()),
              ),
            ),
            ListRow(
              title: l.hijriAdjust,
              trailing: _Dropdown<int>(
                value: s.hijriOffset,
                options: const [-2, -1, 0, 1, 2],
                label: l.days,
                // Ramadan alarms depend on the Hijri date, so rebook.
                onChanged: (d) => ctrl.update(s.copyWith(hijriOffset: d)),
              ),
            ),
          ],
        ),
        InsetSection(
          header: l.location,
          footer: s.locationMode == LocationMode.auto
              ? l.locationFooterAuto
              : l.locationFooterManual,
          children: [
            ListRow(
              title: l.useMyLocation,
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
                  ? l.currentPlace
                  : l.city,
              subtitle: s.city.isEmpty ? l.notSet : s.city,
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
                            tooltip: l.updateLocation,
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
          header: l.reliability,
          footer: l.reliabilityFooter,
          children: [
            permRow(
              l.notifications,
              l.notificationsWhy,
              Icons.notifications,
              perms?.notifications,
              PermissionsService.requestNotifications,
            ),
            permRow(
              l.exactAlarms,
              l.exactAlarmsWhy,
              Icons.alarm,
              perms?.exactAlarms,
              PermissionsService.requestExactAlarms,
            ),
            permRow(
              l.unrestrictedBattery,
              l.batteryWhy,
              Icons.battery_full,
              perms?.batteryUnrestricted,
              PermissionsService.requestBatteryExemption,
            ),
            ListRow(
              leading: Icons.help_outline,
              title: l.phoneInstructions,
              subtitle: 'dontkillmyapp.com',
              onTap: PermissionsService.openDontKillMyApp,
            ),
            ListRow(
              leading: Icons.monitor_heart_outlined,
              title: l.alertStatus,
              subtitle: refresh.status.scheduledThrough == null
                  ? l.noAlertsBooked
                  : l.alertsBookedUntil(
                      refresh.status.alertCount,
                      Fmt.pattern(l, 'd MMM', refresh.status.scheduledThrough!),
                    ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DiagnosticsScreen()),
              ),
            ),
          ],
        ),
        InsetSection(
          header: l.appearance,
          children: [
            ListRow(
              title: l.language,
              trailing: _Dropdown<AppLanguage>(
                value: s.language,
                options: AppLanguage.values,
                label: l.languageName,
                // Notification text and the widget use the language too.
                onChanged: (v) => ctrl.update(s.copyWith(language: v)),
              ),
            ),
            ListRow(
              title: l.themeMode,
              trailing: _Dropdown<AppThemeMode>(
                value: s.themeMode,
                options: AppThemeMode.values,
                label: l.themeName,
                onChanged: (m) =>
                    ctrl.update(s.copyWith(themeMode: m), reschedule: false),
              ),
            ),
            ListRow(
              title: l.colorScheme,
              trailing: _Dropdown<String>(
                value: s.colorName,
                options: seedColors.keys.toList(),
                label: l.colorName,
                onChanged: (n) =>
                    ctrl.update(s.copyWith(colorName: n), reschedule: false),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '${l.appName} 3.1.0 · ${l.about}',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

IconData _styleIcon(AlertStyle s) => switch (s) {
  AlertStyle.sound => Icons.volume_up,
  AlertStyle.vibrate => Icons.vibration,
  AlertStyle.silent => Icons.notifications_paused_outlined,
};

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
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
