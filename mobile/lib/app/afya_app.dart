import 'package:flutter/material.dart';

/// Root widget. Routing, the role gate, the design system and localization (Swahili first, then English)
/// are added here as features are built. See HCP-UX-004 section 22.
class AfyaApp extends StatelessWidget {
  const AfyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Afya Hub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF163A5C)),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(child: Text('Afya Hub')),
      ),
    );
  }
}
