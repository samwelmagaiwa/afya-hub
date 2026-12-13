import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/app_localizations.dart';
import '../shared/design_system/afya_theme.dart';

/// Root widget. Swahili is the default language, English is the alternative (HCP-UX-004 section 2).
/// Routing and the role gate are added here as features are built (section 22).
class AfyaApp extends StatelessWidget {
  const AfyaApp({super.key, this.home, this.locale});

  /// The first screen. Defaults to a placeholder until sign-in and the role gate exist.
  final Widget? home;

  /// Forces a language; null follows the device and falls back to Swahili.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: buildAfyaTheme(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (device, supported) {
        for (final s in supported) {
          if (s.languageCode == device?.languageCode) return s;
        }
        return const Locale('sw');
      },
      home: home ?? const Scaffold(body: Center(child: Text('Afya Hub'))),
    );
  }
}
