import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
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
            // The one screen that must be readable at a glance, under stress: a red-tinted card, big type.
            SoftCard(
              color: AfyaColors.dangerTint,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleIcon(Icons.emergency_outlined, size: 52, background: Colors.white, color: AfyaColors.danger),
                  const SizedBox(width: AfyaSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: AfyaSpacing.xs),
                        Text(g.message, style: Theme.of(context).textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (g.emergencyNumber != null) ...[
              const SizedBox(height: AfyaSpacing.m),
              SoftCard(
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        l.emergencyNumber(g.emergencyNumber!),
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: l.copy,
                      icon: const Icon(Icons.copy),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: g.emergencyNumber!));
                        messenger.showSnackBar(SnackBar(content: Text(l.copied)));
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AfyaSpacing.m),
            for (final (i, step) in g.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
                child: SoftCard(
                  padding: const EdgeInsets.all(AfyaSpacing.m - 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AfyaColors.primary, shape: BoxShape.circle),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: AfyaSpacing.m - 4),
                      Expanded(child: Text(step, style: Theme.of(context).textTheme.bodyLarge)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AfyaSpacing.m),
            Text(g.disclaimer, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
