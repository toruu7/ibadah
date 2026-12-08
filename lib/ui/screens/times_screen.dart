import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/prayer.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';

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
    final fmt = DateFormat.jm();

    final label = switch (_offset) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => DateFormat('EEE, d MMM').format(date),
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
      title: 'Salah Times',
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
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
          const Padding(
            padding: EdgeInsets.all(30),
            child: Text(
              'Set your location in Settings to see prayer times.',
              textAlign: TextAlign.center,
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 24, 18, 32),
            child: Column(
              children: [
                for (final p in _shown)
                  _Row(
                    name: p.label,
                    time: fmt.format(day.timeOf(p).toLocal()),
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
                    _SunCell('Sunrise', fmt.format(day.sunrise.toLocal())),
                    VerticalDivider(
                      color: cs.onSurface,
                      indent: 10,
                      endIndent: 10,
                      thickness: 1,
                    ),
                    _SunCell('Sunset', fmt.format(day.maghrib.toLocal())),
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
  });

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
            tooltip: alertOn ? 'Alert on' : 'Alert off',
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
