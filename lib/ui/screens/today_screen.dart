import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/prayer.dart';
import '../../core/prayer_calc.dart';
import '../../core/strings.dart';
import '../../services/format.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import '../widgets/hadith_card.dart';
import '../widgets/ramadan_card.dart';
import '../widgets/status_banner.dart';

/// Home page with the version-2 layout: "Time for", the current prayer, what is
/// next, a countdown, then the daily hadith. In Ramadan a Suhoor / Iftar card
/// appears above the hadith.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final l = ref.watch(stringsProvider);
    final hijri = ref.watch(hijriProvider);
    final cs = Theme.of(context).colorScheme;

    return AppPage(
      title: l.appName,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.my_location,
                    color: cs.onTertiaryContainer,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      s.city.isEmpty ? l.noLocation : s.city,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: cs.onTertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 202),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hijri.format(l),
                    maxLines: 1,
                    style: TextStyle(fontSize: 14, color: cs.primaryFixed),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      children: [
        const StatusBanner(),
        const _NowAndNext(),
        const SizedBox(height: 50),
        if (hijri.isRamadan) ...[
          RamadanCard(day: hijri.day),
          const SizedBox(height: 24),
        ],
        const HadithCard(),
      ],
    );
  }
}

class _NowAndNext extends ConsumerWidget {
  const _NowAndNext();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(threeDaysProvider);
    final l = ref.watch(stringsProvider);
    final cs = Theme.of(context).colorScheme;
    if (days == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            l.setLocationForTimes,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return SecondTicker(
      builder: (context, now) {
        final (cur, next) = PrayerCalc.currentAndNext(days, now);
        final current = switch (cur?.prayer) {
          Prayer.sunrise => l.freshStart,
          null => '—',
          final p => l.prayer(p),
        };
        final remaining = next == null
            ? Duration.zero
            : next.at.difference(now);

        return Column(
          children: [
            const SizedBox(height: 20),
            Text(l.timeFor, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                current,
                key: ValueKey(current),
                style: TextStyle(color: cs.tertiary, fontSize: 42),
              ),
            ),
            const SizedBox(height: 20),
            if (next != null)
              Text(
                l.nextUpAt(l.prayer(next.prayer), Fmt.time(l, next.at)),
                style: const TextStyle(fontSize: 16),
              ),
            const SizedBox(height: 20),
            Text(
              l.after,
              style: TextStyle(color: cs.primaryFixed, fontSize: 18),
            ),
            const SizedBox(height: 16),
            _Countdown(remaining, l),
            Padding(
              padding: const EdgeInsets.only(top: 50),
              child: Divider(
                color: cs.primary.withValues(alpha: 0.2),
                indent: 65,
                endIndent: 65,
                height: 0,
                thickness: 1,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Hours, minutes and seconds in three aligned columns.
class _Countdown extends StatelessWidget {
  const _Countdown(this.d, this.l);
  final Duration d;
  final L l;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String two(int n) => l.n(n.toString().padLeft(2, '0'));
    Widget cell(String value, String label) => SizedBox(
      width: 84,
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: cs.tertiary)),
        ],
      ),
    );
    Widget sep() => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        '-',
        style: TextStyle(fontSize: 22, color: cs.onSurfaceVariant),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        cell(two(d.inHours), l.hours),
        sep(),
        cell(two(d.inMinutes.remainder(60)), l.mins),
        sep(),
        cell(two(d.inSeconds.remainder(60)), l.secs),
      ],
    );
  }
}
