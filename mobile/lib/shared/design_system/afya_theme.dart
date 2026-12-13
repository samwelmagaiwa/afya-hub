import 'package:flutter/material.dart';

/// App-wide visual design. Colors come from a single seed so patient and provider areas look the same.
ThemeData buildAfyaTheme() {
  const seed = Color(0xFF163A5C);
  final scheme = ColorScheme.fromSeed(seedColor: seed);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
    ),
    // Every tappable control is at least 48 logical pixels high.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
  );
}
