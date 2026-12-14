import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/clinical_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'visit_detail_screen.dart';

final patientEncountersProvider = FutureProvider.autoDispose<List<Encounter>>((ref) {
  return ref.watch(encounterRepositoryProvider).mineAsPatient();
});

final professionalEncountersProvider = FutureProvider.autoDispose<List<Encounter>>((ref) {
  return ref.watch(encounterRepositoryProvider).mineAsProfessional();
});

/// Visit history (designs 7 and 24): the consultations the patient and their dependants have had. Opening one
/// shows its signed records; the server audits that read.
class VisitHistoryScreen extends ConsumerWidget {
  const VisitHistoryScreen({super.key, this.asProvider = false});

  final bool asProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final source = asProvider ? professionalEncountersProvider : patientEncountersProvider;
    final value = ref.watch(source);
    return Scaffold(
      appBar: AppBar(title: Text(asProvider ? l.providerConsultationsTitle : l.visitHistoryTitle)),
      body: AsyncBody<List<Encounter>>(
        value: value,
        onRetry: () => ref.invalidate(source),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.history, title: l.visitsEmptyTitle, message: l.visitsEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(source.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
              itemBuilder: (context, i) {
                final e = items[i];
                return Card(
                  child: ListTile(
                    leading: InitialsAvatar(name: asProvider ? e.subject.publicId : e.providerName),
                    title: Text(asProvider ? l.patientReference(e.subject.publicId) : e.providerName),
                    subtitle: Text('${Fmt.dayAndTime(context, e.startedAt)}\n${e.family.label(l)} · ${e.mode.label(l)}'),
                    isThreeLine: true,
                    trailing: StatusChip(label: e.status.label(l), tone: e.status.tone),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => VisitDetailScreen(encounterId: e.id, asProvider: asProvider),
                    )),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
