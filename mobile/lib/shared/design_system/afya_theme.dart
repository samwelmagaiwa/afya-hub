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
    // Shapes shared by the designs: soft cards, rounded fields, pill chips.
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.m),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      height: 68,
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
    ),
  );
}

/// Spacing scale (8 px grid) and radii taken from the designs.
class AfyaSpacing {
  const AfyaSpacing._();

  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;

  /// Screen edge padding used by every design.
  static const double screen = 20;

  /// Card and field corner radius.
  static const double radius = 14;
}

/// Meaning of a colour, never the only signal: chips also carry text.
enum Tone { neutral, success, warning, danger, info }

/// Container and text colours for a [Tone], derived from the theme so dark mode and contrast stay consistent.
({Color background, Color foreground}) toneColors(BuildContext context, Tone tone) {
  final scheme = Theme.of(context).colorScheme;
  switch (tone) {
    case Tone.success:
      return (background: const Color(0xFFDDF3E4), foreground: const Color(0xFF14532D));
    case Tone.warning:
      return (background: const Color(0xFFFDF0CF), foreground: const Color(0xFF7A4B00));
    case Tone.danger:
      return (background: const Color(0xFFFCE0DE), foreground: const Color(0xFF8A1C13));
    case Tone.info:
      return (background: scheme.primaryContainer, foreground: scheme.onPrimaryContainer);
    case Tone.neutral:
      return (background: scheme.surfaceContainerHighest, foreground: scheme.onSurfaceVariant);
  }
}
