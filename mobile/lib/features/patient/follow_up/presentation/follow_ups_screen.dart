import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'follow_up_providers.dart';
import 'follow_up_screen.dart';

/// The questions a clinician asked the patient to answer after a visit, newest first.
class FollowUpsScreen extends ConsumerWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myFollowUpsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.fuTitle)),
      body: AsyncBody<List<FollowUp>>(
        value: value,
        onRetry: () => ref.invalidate(myFollowUpsProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.event_repeat, title: l.fuEmptyTitle, message: l.fuEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myFollowUpsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s + 4),
              itemBuilder: (context, i) => _FollowUpCard(followUp: items[i]),
            ),
          );
        },
      ),
    );
  }
}

class _FollowUpCard extends ConsumerWidget {
  const _FollowUpCard({required this.followUp});

  final FollowUp followUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final f = followUp;
    final when = switch (f.status) {
      FollowUpStatus.scheduled => l.fuDueOn(Fmt.dayAndTime(context, f.dueAt)),
      FollowUpStatus.due => l.fuAnswerBy(Fmt.dayAndTime(context, f.answerBy)),
      _ => Fmt.day(context, f.dueAt),
    };
    return SoftCard(
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FollowUpScreen(followUpId: f.id)));
        ref.invalidate(myFollowUpsProvider);
      },
      child: Row(
        children: [
          const CircleIcon(Icons.event_repeat, size: 44, background: Colors.white),
          const SizedBox(width: AfyaSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.episodeTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(when, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: AfyaSpacing.s),
          StatusChip(label: f.status.label(l, forPatient: true), tone: f.status.tone(forPatient: true)),
        ],
      ),
    );
  }
}
