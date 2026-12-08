import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/format.dart';
import '../../state/providers.dart';
import 'common.dart';

/// Suhoor end and Iftar for today, with a countdown to whichever comes next.
class RamadanCard extends ConsumerWidget {
  const RamadanCard({super.key, required this.day});
  final int day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(threeDaysProvider);
    final l = ref.watch(stringsProvider);
    final cs = Theme.of(context).colorScheme;
    if (days == null) return const SizedBox.shrink();
    final today = days[1];
    final tomorrow = days[2];

    return GroupCard(
      child: SecondTicker(
        builder: (context, now) {
          // After Iftar, the next thing to count down to is tomorrow's Suhoor end.
          final (String Function(String) label, DateTime target) =
              now.isBefore(today.fajr)
              ? (l.untilSuhoorEnds, today.fajr)
              : now.isBefore(today.maghrib)
              ? (l.untilIftar, today.maghrib)
              : (l.untilSuhoorEnds, tomorrow.fajr);
          final left = target.difference(now);
          String two(int n) => n.toString().padLeft(2, '0');
          final leftText = l.n(
            '${left.inHours}:${two(left.inMinutes.remainder(60))}:'
            '${two(left.inSeconds.remainder(60))}',
          );
          final suhoorDay = now.isBefore(today.maghrib) ? today : tomorrow;

          Widget cell(String title, DateTime t, {String? note}) => Expanded(
            child: Column(
              children: [
                Text(title, style: TextStyle(fontSize: 14, color: cs.tertiary)),
                const SizedBox(height: 8),
                Text(Fmt.time(l, t), style: const TextStyle(fontSize: 20)),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );

          return Column(
            children: [
              Row(
                children: [
                  Icon(Icons.nightlight_round, size: 16, color: cs.tertiary),
                  const SizedBox(width: 8),
                  Text(
                    l.ramadanDay(day),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: cs.tertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              IntrinsicHeight(
                child: Row(
                  children: [
                    cell(
                      l.suhoorEnds,
                      suhoorDay.fajr,
                      note:
                          '${l.imsak} ${Fmt.time(l, suhoorDay.fajr.subtract(const Duration(minutes: 10)))}',
                    ),
                    VerticalDivider(
                      color: cs.onSurface.withValues(alpha: 0.3),
                      thickness: 1,
                    ),
                    cell(l.iftar, today.maghrib),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                label(leftText),
                style: TextStyle(fontSize: 15, color: cs.primaryFixed),
              ),
            ],
          );
        },
      ),
    );
  }
}
