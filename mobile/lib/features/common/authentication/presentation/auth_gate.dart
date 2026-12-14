import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/security/session.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/shell/presentation/patient_shell.dart';
import '../../../provider/shell/presentation/provider_shell.dart';
import '../../registration/presentation/professional_status_screen.dart';
import 'role_chooser_screen.dart';
import 'welcome_screen.dart';

/// Chooses the first screen from the session and from what the server knows about the account.
/// This only decides what is shown; the backend checks every permission on every request.
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    // Load a stored session once, after the first frame so providers are ready.
    Future.microtask(() => ref.read(sessionManagerProvider).restore());
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(sessionStatusProvider);
    switch (status) {
      case SessionStatus.restoring:
        return const Scaffold(body: LoadingView());
      case SessionStatus.signedOut:
        return const WelcomeScreen();
      case SessionStatus.signedIn:
        return const _SignedInGate();
    }
  }
}

class _SignedInGate extends ConsumerWidget {
  const _SignedInGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // Use the language saved on the patient record the first time, unless the person already chose one.
    ref.listen(accountContextProvider, (_, next) {
      final lang = next.asData?.value.patient?.preferredLanguage;
      if (lang != null && ref.read(localeProvider) == null) {
        ref.read(localeProvider.notifier).choose(Locale(lang == 'en' ? 'en' : 'sw'));
      }
    });
    final account = ref.watch(accountContextProvider);
    return account.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(
        body: Column(
          children: [
            Expanded(
              child: ErrorView(
                error: e,
                message: null,
                onRetry: () => ref.invalidate(accountContextProvider),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton(
                onPressed: () => ref.read(sessionManagerProvider).signOut(),
                child: Text(l.signOut),
              ),
            ),
          ],
        ),
      ),
      data: (ctx) {
        if (ctx.patient != null) return PatientShell(context: ctx);
        final professional = ctx.professional;
        if (professional != null) {
          return professional.bookable ? ProviderShell(context: ctx) : const ProfessionalStatusScreen(standalone: true);
        }
        return const RoleChooserScreen();
      },
    );
  }
}
