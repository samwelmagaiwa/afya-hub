import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/state_views.dart';
import 'care_episode_screen.dart';
import 'follow_up_provider_data.dart';

/// The follow-ups of the clinician's patients. It opens on the answers that need a review.
class AssignedFollowUpsScreen extends ConsumerStatefulWidget {
  const AssignedFollowUpsScreen({super.key});

  @override
  ConsumerState<AssignedFollowUpsScreen> createState() => _AssignedFollowUpsScreenState();
}

class _AssignedFollowUpsScreenState extends ConsumerState<AssignedFollowUpsScreen> {
  static const _filters = <FollowUpStatus?>[FollowUpStatus.needsReview, FollowUpStatus.responded, null];

  FollowUpStatus? _filter = FollowUpStatus.needsReview;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(assignedFollowUpsProvider(_filter));
    return Scaffold(
      appBar: AppBar(title: Text(l.fuAssignedTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.s, AfyaSpacing.screen, 0),
            child: Wrap(
              spacing: AfyaSpacing.s,
              children: [
                for (final f in _filters)
                  ChoiceChip(
                    label: Text(f?.label(l) ?? l.fuFilterAll),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody<List<FollowUp>>(
              value: value,
              onRetry: () => ref.invalidate(assignedFollowUpsProvider(_filter)),
              data: (items) => items.isEmpty
                  ? EmptyView(icon: Icons.event_repeat, title: l.fuEmptyTitle)
                  : ListView(
                      padding: const EdgeInsets.all(AfyaSpacing.screen),
                      children: [
                        for (final f in items)
                          FollowUpTile(
                            followUp: f,
                            title: f.episodeTitle,
                            subtitle: '${l.patientReference(f.patientReference)}\n${Fmt.day(context, f.dueAt)}',
                            onReturn: () => ref.invalidate(assignedFollowUpsProvider(_filter)),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
