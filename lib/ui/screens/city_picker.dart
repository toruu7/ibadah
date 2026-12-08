import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cities.dart';
import '../../core/settings.dart';
import '../../state/providers.dart';

/// Searchable list of built-in cities. Works offline.
class CityPicker extends ConsumerStatefulWidget {
  const CityPicker({super.key, this.onPicked});

  /// Called after saving; defaults to popping the page.
  final VoidCallback? onPicked;

  @override
  ConsumerState<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends ConsumerState<CityPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = ref.watch(settingsProvider);
    final list = cities
        .where((c) => c.label.toLowerCase().contains(_q.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        forceMaterialTransparency: true,
        titleSpacing: 0,
        title: Text(
          ref.watch(stringsProvider).chooseCity,
          style: TextStyle(fontSize: 24, color: cs.primaryFixedDim),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: CupertinoSearchTextField(
              autofocus: false,
              placeholder: ref.watch(stringsProvider).search,
              style: TextStyle(color: cs.onSurface),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 0.5, indent: 16, color: cs.outlineVariant),
              itemBuilder: (_, i) {
                final c = list[i];
                final selected = current.city == c.label;
                return ListTile(
                  title: Text(c.name),
                  subtitle: Text(c.country),
                  trailing: selected
                      ? Icon(Icons.check, color: cs.primary)
                      : null,
                  onTap: () async {
                    await ref
                        .read(settingsProvider.notifier)
                        .update(
                          current.copyWith(
                            locationMode: LocationMode.manual,
                            latitude: c.lat,
                            longitude: c.lng,
                            city: c.label,
                          ),
                          reschedule: false,
                        );
                    ref
                        .read(refreshProvider.notifier)
                        .run('city chosen', useGps: false);
                    if (!context.mounted) return;
                    if (widget.onPicked != null) {
                      widget.onPicked!();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
