import 'package:flutter/material.dart';

/// Colours measured from the MNH Care design (`design one.png`): royal blue primary, soft blue tints, white cards.
class AfyaColors {
  const AfyaColors._();

  /// Buttons, selected chips, active navigation, links.
  static const Color primary = Color(0xFF0450D6);

  /// Darker end of the hero gradient and the queue header.
  static const Color primaryDeep = Color(0xFF024AD2);

  /// Lighter end of the hero gradient.
  static const Color primaryBright = Color(0xFF0266D6);

  /// Icon circles on the quick-action grid and record tiles.
  static const Color iconCircle = Color(0xFFD6E4FE);

  /// Soft blue panels (booked summary, queue number, featured banner).
  static const Color tint = Color(0xFFEAF2FE);
  static const Color tintStrong = Color(0xFFDEEAFE);

  /// Screen background and card/field fill.
  static const Color background = Color(0xFFF7FAFF);
  static const Color field = Color(0xFFF2F6FE);
  static const Color hairline = Color(0xFFE2E9F8);

  /// Text. Every text colour here is at least 4.5:1 on white and on the card fill (WCAG AA); inkHint is the quietest.
  static const Color ink = Color(0xFF0B1033);
  static const Color inkSoft = Color(0xFF4A5780);
  static const Color inkHint = Color(0xFF667090);

  /// Status and accents. Each chip pairs a tint with an ink of at least 4.5:1 on it; white on [badge] is 4.8:1, white on
  /// [success] 3.6:1 (large icons only).
  static const Color success = Color(0xFF059A57);

  /// Neutral chip fill: deeper than the card fill so a chip stays visible on a tinted card (inkSoft on it is 5.8:1).
  static const Color neutralTint = Color(0xFFE3E9F6);
  static const Color successTint = Color(0xFFD3F0DE);
  static const Color successInk = Color(0xFF0E6B3C);
  static const Color warningTint = Color(0xFFFFF0DB);
  static const Color warningInk = Color(0xFF8A5200);
  static const Color star = Color(0xFFF99E11);
  static const Color danger = Color(0xFFD80609);
  static const Color dangerTint = Color(0xFFFCE9EE);
  static const Color badge = Color(0xFFD92B29);
}

/// App-wide visual design. Patient and provider areas share it.
ThemeData buildAfyaTheme() {
  final base = ColorScheme.fromSeed(seedColor: AfyaColors.primary, surface: Colors.white);
  final scheme = base.copyWith(
    primary: AfyaColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AfyaColors.iconCircle,
    onPrimaryContainer: AfyaColors.primary,
    secondaryContainer: AfyaColors.tintStrong,
    onSecondaryContainer: AfyaColors.primary,
    surface: Colors.white,
    onSurface: AfyaColors.ink,
    onSurfaceVariant: AfyaColors.inkSoft,
    surfaceContainerLowest: AfyaColors.field,
    surfaceContainerLow: AfyaColors.tint,
    surfaceContainer: AfyaColors.tint,
    surfaceContainerHigh: AfyaColors.tintStrong,
    surfaceContainerHighest: AfyaColors.field,
    outline: AfyaColors.inkHint,
    outlineVariant: AfyaColors.hairline,
    error: AfyaColors.danger,
    onError: Colors.white,
  );
  const radius = AfyaSpacing.radius;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final textTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
  ).textTheme.apply(bodyColor: AfyaColors.ink, displayColor: AfyaColors.ink);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: AfyaColors.background,
    textTheme: textTheme.copyWith(
      headlineMedium: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
      headlineSmall: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: AfyaColors.background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AfyaColors.ink),
    ),
    // Every tappable control is at least 48 logical pixels high.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        disabledBackgroundColor: AfyaColors.hairline,
        disabledForegroundColor: AfyaColors.inkHint,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
        foregroundColor: AfyaColors.primary,
        side: const BorderSide(color: AfyaColors.hairline),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: AfyaColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    // Shapes shared by the designs: white cards with a hairline and a very soft shadow, rounded fields, pill chips.
    cardTheme: CardThemeData(
      // The designs' very soft blue shadow under every card.
      elevation: 4,
      shadowColor: const Color(0x800450D6),
      margin: EdgeInsets.zero,
      color: AfyaColors.field,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: const BorderSide(color: AfyaColors.hairline),
      ),
    ),
    // Overlays and controls share the cards' soft look: rounded sheets and dialogs, a floating dark snack bar,
    // and blue controls (a checkbox or switch that is on is always the primary colour).
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AfyaColors.ink),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AfyaColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AfyaColors.primary,
      foregroundColor: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: AfyaColors.inkHint, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AfyaColors.primary : Colors.transparent,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AfyaColors.primary : AfyaColors.hairline,
      ),
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AfyaColors.primary : AfyaColors.inkHint,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AfyaColors.field,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AfyaColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AfyaColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AfyaColors.primary, width: 1.5),
      ),
      hintStyle: const TextStyle(color: AfyaColors.inkHint),
      contentPadding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.m),
    ),
    // The design's bottom bar is flat: icon over label, the active destination in blue, no indicator pill.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AfyaColors.primary : AfyaColors.inkHint,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? AfyaColors.primary : AfyaColors.inkHint,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: const BorderSide(color: AfyaColors.hairline),
      backgroundColor: AfyaColors.field,
      selectedColor: AfyaColors.primary,
      labelStyle: const TextStyle(color: AfyaColors.ink, fontWeight: FontWeight.w500),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      checkmarkColor: Colors.white,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AfyaColors.field,
        foregroundColor: AfyaColors.inkSoft,
        selectedBackgroundColor: AfyaColors.primary,
        selectedForegroundColor: Colors.white,
        side: const BorderSide(color: AfyaColors.hairline),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AfyaColors.hairline, space: 1),
    tabBarTheme: const TabBarThemeData(
      labelColor: AfyaColors.primary,
      unselectedLabelColor: AfyaColors.inkHint,
      indicatorColor: AfyaColors.primary,
      dividerColor: AfyaColors.hairline,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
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

/// Container and text colours for a [Tone].
({Color background, Color foreground}) toneColors(BuildContext context, Tone tone) {
  switch (tone) {
    case Tone.success:
      return (background: AfyaColors.successTint, foreground: AfyaColors.successInk);
    case Tone.warning:
      return (background: AfyaColors.warningTint, foreground: AfyaColors.warningInk);
    case Tone.danger:
      return (background: AfyaColors.dangerTint, foreground: AfyaColors.danger);
    case Tone.info:
      return (background: AfyaColors.tintStrong, foreground: AfyaColors.primary);
    case Tone.neutral:
      return (background: AfyaColors.neutralTint, foreground: AfyaColors.inkSoft);
  }
}
