import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/illustrations.dart';
import '../../../../shared/widgets/language_switch.dart';
import '../../emergency/presentation/emergency_screen.dart';
import 'onboarding_screen.dart';
import 'sign_in_screen.dart';

/// First screen for someone who is signed out (design one, screen 1): logo, an illustration panel, the headline,
/// "Get started" and "Learn more". The design's hospital photo is replaced by a drawn panel (the app ships no photos).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const Positioned(left: 0, right: 0, bottom: 0, child: BrandWaves(height: 150)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.screen + 4, vertical: AfyaSpacing.l),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The language is chosen here, before anything else, and is remembered.
                        const Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
                        const SizedBox(height: AfyaSpacing.s),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const AfyaLogo(size: 40),
                            const SizedBox(width: AfyaSpacing.s),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.appName,
                                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    l.brandTagline,
                                    style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.primary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AfyaSpacing.m),
                        const _HeroPanel(),
                        const SizedBox(height: AfyaSpacing.m),
                        Text(l.welcomeTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                        const SizedBox(height: AfyaSpacing.s),
                        Text(
                          l.welcomeBody,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                        ),
                        const SizedBox(height: AfyaSpacing.l),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SignInScreen())),
                          child: Text(l.getStarted),
                        ),
                        const SizedBox(height: AfyaSpacing.xs),
                        TextButton(
                          onPressed: () => Navigator.of(
                            context,
                          ).push(MaterialPageRoute<void>(builder: (_) => const OnboardingScreen())),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(l.learnMore, style: const TextStyle(decoration: TextDecoration.underline)),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward, size: 16),
                            ],
                          ),
                        ),
                        // Safety first: emergency guidance is public and one tap away without signing in.
                        TextButton.icon(
                          onPressed: () => Navigator.of(
                            context,
                          ).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen())),
                          icon: const Icon(Icons.emergency_outlined, size: 18),
                          label: Text(l.emergencyHelp),
                        ),
                        const SizedBox(height: AfyaSpacing.xl),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A drawn stand-in for the design's hospital photo: a hospital scene in the app's palette.
class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) {
    // A short picture, not a tall panel: the title and the Get started button must be on the first screen.
    return const Center(child: Illustration(IllustrationKind.hospital, height: 140));
  }
}
