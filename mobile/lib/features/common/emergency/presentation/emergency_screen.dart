import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/state_views.dart';

final emergencyGuidanceProvider = FutureProvider.autoDispose.family<EmergencyGuidance, String>((ref, language) {
  return ref.watch(accountRepositoryProvider).emergencyGuidance(language);
});

/// The public emergency guidance. It needs no sign-in, so it works from the welcome screen and while the rest
/// of the platform is unavailable. If even that call fails, a fixed sentence still tells the person what to do.
class EmergencyScreen extends ConsumerWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final guidance = ref.watch(emergencyGuidanceProvider(language));
    return Scaffold(
      appBar: AppBar(title: Text(l.emergencyTitle)),
      body: guidance.when(
        loading: () => const LoadingView(),
        error: (e, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              child: InlineMessage(l.emergencyOfflineFallback),
            ),
            Expanded(child: ErrorView(error: e, onRetry: () => ref.invalidate(emergencyGuidanceProvider(language)))),
          ],
        ),
        data: (g) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            if (!g.approved) ...[InlineMessage(l.emergencyPending, tone: Tone.warning), const SizedBox(height: AfyaSpacing.m)],
            Text(g.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AfyaSpacing.s),
            Text(g.message, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: AfyaSpacing.m),
            for (final (i, step) in g.steps.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(radius: 12, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
                    const SizedBox(width: AfyaSpacing.s),
                    Expanded(child: Text(step)),
                  ],
                ),
              ),
            if (g.emergencyNumber != null) ...[
              const SizedBox(height: AfyaSpacing.m),
              SelectableText(l.emergencyNumber(g.emergencyNumber!), style: Theme.of(context).textTheme.titleLarge),
            ],
            const SizedBox(height: AfyaSpacing.m),
            Text(g.disclaimer, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
