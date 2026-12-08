import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import 'common.dart';

/// Daily hadith. Loaded once per day from the provider, not on every rebuild.
class HadithCard extends ConsumerWidget {
  const HadithCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final h = ref.watch(hadithProvider);
    final l = ref.watch(stringsProvider);

    return GroupCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book, size: 16, color: cs.tertiary),
              const SizedBox(width: 8),
              Text(
                l.dailyHadith,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: cs.tertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: h.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => _offline(context, ref),
              data: (hadith) {
                if (hadith == null) return _offline(context, ref);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      hadith.text,
                      style: TextStyle(
                        fontSize: 18,
                        height: 2,
                        wordSpacing: 3,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.hadithRef(hadith.collection, hadith.number),
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _offline(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final l = ref.watch(stringsProvider);
    return Row(
      children: [
        Expanded(
          child: Text(
            l.hadithOffline,
            style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant),
          ),
        ),
        TextButton(
          onPressed: () => ref.invalidate(hadithProvider),
          child: Text(l.retry),
        ),
      ],
    );
  }
}
