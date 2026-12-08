import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/settings.dart';

/// Colour seeds kept from version 2.
const seedColors = <String, Color>{
  'Purple': Colors.deepPurpleAccent,
  'Blue': Colors.blueAccent,
  'Green': Colors.greenAccent,
  'Red': Colors.redAccent,
};

const appFont = 'ReemKufi';

ThemeMode toThemeMode(AppThemeMode m) => switch (m) {
  AppThemeMode.light => ThemeMode.light,
  AppThemeMode.dark => ThemeMode.dark,
  AppThemeMode.system => ThemeMode.system,
};

ThemeData buildTheme(String colorName, Brightness brightness) {
  final seed = seedColors[colorName] ?? seedColors['Purple']!;
  final cs = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  // Same page tone as version 2: the scheme's onSecondary colour, which is a
  // soft tint of the seed (light) or a deep tinted shade (dark), never pure black.
  final page = cs.onSecondary;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    brightness: brightness,
    fontFamily: appFont,
    scaffoldBackgroundColor: page,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );

  return base.copyWith(textTheme: base.textTheme.apply(fontFamily: appFont));
}

/// Card colour used by version 2 (elevated cards on the tinted page).
Color cardColor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceBright;
