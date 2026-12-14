import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/language_switch.dart';
import '../../../../shared/widgets/failure_message.dart';

/// Sign-in (design one screen 2, designs 2 and 3). The credentials are typed on the identity provider's own
/// page in the system browser, never in this app: that keeps passwords and one-time codes out of the app and keeps
/// the provider's second-factor rules in force. So the in-app password, OTP and social buttons of the designs
/// are not built (see docs/ui-screen-inventory.md).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionManagerProvider).signIn();
      // The gate now shows the signed-in area; remove this screen and the welcome screen above it.
      navigator.popUntil((route) => route.isFirst);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // A cancelled sign-in is not an error worth shouting about.
        _error = e.kind == FailureKind.cancelled ? null : failureMessage(l, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AfyaSpacing.screen),
            child: LanguageSwitch(),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          const Positioned(left: 0, right: 0, bottom: 0, child: BrandWaves(height: 130)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen + 4),
              children: [
                const SizedBox(height: AfyaSpacing.xl),
                const Center(child: AfyaLogo(size: 56)),
                const SizedBox(height: AfyaSpacing.m),
                Text(l.signInTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AfyaSpacing.xs),
                Text(
                  l.signInSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                ),
                const SizedBox(height: AfyaSpacing.xl),
                SoftCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleIcon(Icons.verified_user_outlined, size: 40),
                      const SizedBox(width: AfyaSpacing.m - 4),
                      Expanded(child: Text(l.signInExplain, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
                const SizedBox(height: AfyaSpacing.l),
                if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.m)],
                BusyButton(label: l.signInButton, busy: _busy, onPressed: _signIn),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
