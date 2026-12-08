import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/prayer.dart';
import '../../core/strings.dart';
import '../../services/format.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import 'timetable_screen.dart';

/// Version-2 Salah Times layout: day heading, a two-column list of prayers, then
/// a Sunrise / Sunset card. Adds day navigation and a bell per prayer.
class TimesScreen extends ConsumerStatefulWidget {
  const TimesScreen({super.key});

  @override
  ConsumerState<TimesScreen> createState() => _TimesScreenState();
}

class _TimesScreenState extends ConsumerState<TimesScreen> {
  int _offset = 0; // days from today

  static const _shown = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
    Prayer.qiyam,
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today =
        ref.watch(dateProvider).valueOrNull ??
        DateTime(now.year, now.month, now.day);
    final date = DateTime(today.year, today.month, today.day + _offset);
    final day = ref.watch(dayProvider(date));
    final settings = ref.watch(settingsProvider);
    final l = ref.watch(stringsProvider);
    String fmt(DateTime t) => Fmt.time(l, t);

    final label = switch (_offset) {
      0 => l.today,
      1 => l.tomorrow,
      -1 => l.yesterday,
      _ => Fmt.pattern(l, 'EEE, d MMM', date),
    };

    Prayer? next;
    if (day != null) {
      for (final p in _shown) {
        if (day.timeOf(p).isAfter(now)) {
          next = p;
          break;
        }
      }
    }

    return AppPage(
      title: l.salahTimes,
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            tooltip: l.monthlyTimetable,
            icon: Icon(Icons.calendar_month, color: cs.tertiary),
            onPressed: day == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TimetableScreen()),
                  ),
          ),
        ),
      ],
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _offset > -1 ? () => _go(-1) : null,
              icon: const Icon(Icons.chevron_left),
              color: cs.tertiary,
            ),
            GestureDetector(
              onTap: () => setState(() => _offset = 0),
              child: SizedBox(
                width: 150,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cs.tertiary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _offset < 29 ? () => _go(1) : null,
              icon: const Icon(Icons.chevron_right),
              color: cs.tertiary,
            ),
          ],
        ),
        if (day == null)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(l.setLocationForTimes, textAlign: TextAlign.center),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 24, 18, 32),
            child: Column(
              children: [
                for (final p in _shown)
                  _Row(
                    name: l.prayer(p),
                    time: fmt(day.timeOf(p)),
                    l: l,
                    highlighted: _offset == 0 && p == next,
                    alertOn: settings.isEnabled(p),
                    onBell: () {
                      HapticFeedback.lightImpact();
                      ref
                          .read(settingsProvider.notifier)
                          .update(
                            settings.withPrayerEnabled(
                              p,
                              !settings.isEnabled(p),
                            ),
                          );
                    },
                  ),
              ],
            ),
          ),
          Divider(
            color: cs.primary.withValues(alpha: 0.2),
            indent: 100,
            endIndent: 100,
            height: 0,
            thickness: 1,
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: GroupCard(
              child: IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _SunCell(l.sunrise, fmt(day.sunrise)),
                    VerticalDivider(
                      color: cs.onSurface,
                      indent: 10,
                      endIndent: 10,
                      thickness: 1,
                    ),
                    _SunCell(l.sunset, fmt(day.maghrib)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _go(int d) {
    HapticFeedback.selectionClick();
    setState(() => _offset += d);
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.name,
    required this.time,
    required this.highlighted,
    required this.alertOn,
    required this.onBell,
    required this.l,
  });

  final L l;
  final String name;
  final String time;
  final bool highlighted;
  final bool alertOn;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 16,
      color: highlighted ? cs.tertiary : null,
      fontWeight: highlighted ? FontWeight.bold : null,
    );
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(child: Text(name, style: style)),
          Text(time, style: style),
          IconButton(
            onPressed: onBell,
            tooltip: alertOn ? l.alertOn : l.alertOff,
            icon: Icon(
              alertOn
                  ? Icons.notifications_active
                  : Icons.notifications_off_outlined,
              size: 20,
              color: alertOn
                  ? cs.primary
                  : cs.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _SunCell extends StatelessWidget {
  const _SunCell(this.label, this.time);
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: cs.tertiary)),
        const SizedBox(height: 10),
        Text(time, style: const TextStyle(fontSize: 18)),
      ],
    );
  }
}
