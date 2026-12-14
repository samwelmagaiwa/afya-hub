import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/illustrations.dart';
import '../../../../shared/widgets/language_switch.dart';

/// Three intro slides (design 6). Static content, no network.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final slides = [
      (IllustrationKind.search, l.onboardTitle1, l.onboardBody1),
      (IllustrationKind.calendar, l.onboardTitle2, l.onboardBody2),
      (IllustrationKind.shield, l.onboardTitle3, l.onboardBody3),
    ];
    final last = _page == slides.length - 1;
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: AfyaSpacing.s),
          child: Center(child: LanguageSwitch()),
        ),
        leadingWidth: 120,
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.skip))],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final s in slides)
                    Padding(
                      padding: const EdgeInsets.all(AfyaSpacing.screen),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Illustration(s.$1, height: 220),
                          const SizedBox(height: AfyaSpacing.l),
                          Text(s.$2, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                          const SizedBox(height: AfyaSpacing.s),
                          Text(s.$3, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              child: FilledButton(
                onPressed: () {
                  if (last) {
                    Navigator.of(context).pop();
                  } else {
                    _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                  }
                },
                child: Text(last ? l.start : l.next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
