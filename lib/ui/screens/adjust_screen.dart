import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings.dart';
import '../../services/format.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';

/// Per-prayer minute adjustments, to match a local mosque's timetable.
class AdjustScreen extends ConsumerWidget {
  const AdjustScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final l = ref.watch(stringsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = ref.watch(dayProvider(DateTime(now.year, now.month, now.day)));

    void set(AppSettings next) {
      HapticFeedback.selectionClick();
      ctrl.update(next);
    }

    return AppPage(
      title: l.adjustTimes,
      showBack: true,
      actions: [
        if (s.adjust.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () => set(s.copyWith(adjust: const {})),
              child: Text(l.reset),
            ),
          ),
      ],
      children: [
        InsetSection(
          footer: l.adjustTimesHelp,
          children: [
            for (final p in AppSettings.adjustable)
              ListRow(
                title: l.prayer(p),
                subtitle: today == null ? null : Fmt.time(l, today.timeOf(p)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      color: cs.tertiary,
                      onPressed: s.adjustOf(p) > -AppSettings.maxAdjust
                          ? () => set(s.withAdjust(p, s.adjustOf(p) - 1))
                          : null,
                    ),
                    SizedBox(
                      width: 64,
                      child: Text(
                        s.adjustOf(p) == 0
                            ? l.n(0)
                            : '${s.adjustOf(p) > 0 ? '+' : '−'}'
                                  '${l.minutes(s.adjustOf(p).abs())}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: s.adjustOf(p) == 0
                              ? cs.onSurfaceVariant
                              : cs.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      color: cs.tertiary,
                      onPressed: s.adjustOf(p) < AppSettings.maxAdjust
                          ? () => set(s.withAdjust(p, s.adjustOf(p) + 1))
                          : null,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
