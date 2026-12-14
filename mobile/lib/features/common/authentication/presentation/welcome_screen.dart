import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../emergency/presentation/emergency_screen.dart';
import 'onboarding_screen.dart';
import 'sign_in_screen.dart';

/// First screen for someone who is signed out (design one, screen 1).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              ExcludeSemantics(
                child: Icon(Icons.monitor_heart_outlined, size: 96, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: AfyaSpacing.m),
              Text(l.appName, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
              const Spacer(),
              Text(l.welcomeTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
              const SizedBox(height: AfyaSpacing.s),
              Text(l.welcomeBody, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SignInScreen())),
                child: Text(l.getStarted),
              ),
              const SizedBox(height: AfyaSpacing.s),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OnboardingScreen())),
                child: Text(l.learnMore),
              ),
              // Safety first: emergency guidance is public and one tap away without signing in.
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen())),
                icon: const Icon(Icons.emergency_outlined),
                label: Text(l.emergencyHelp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
