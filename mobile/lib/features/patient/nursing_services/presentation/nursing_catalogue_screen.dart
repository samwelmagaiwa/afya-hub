import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/clinical_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';

final nursingProceduresProvider = FutureProvider.autoDispose<List<NursingProcedure>>((ref) {
  return ref.watch(nursingRepositoryProvider).procedures();
});

/// The published nursing procedures (design 23). The catalogue is empty until clinical governance publishes it,
/// which is a normal state and says so. Prices are not in the API and are not shown.
class NursingCatalogueScreen extends ConsumerWidget {
  const NursingCatalogueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(nursingProceduresProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.nursingTitle)),
      body: AsyncBody<List<NursingProcedure>>(
        value: value,
        onRetry: () => ref.invalidate(nursingProceduresProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.healing_outlined, title: l.nursingEmptyTitle, message: l.nursingEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(nursingProceduresProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
              itemBuilder: (context, i) {
                final p = items[i];
                return SoftCard(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => NursingProcedureScreen(procedure: p))),
                  child: Row(
                    children: [
                      const CircleIcon(Icons.healing_outlined, size: 48),
                      const SizedBox(width: AfyaSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(
                              p.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                            ),
                            const SizedBox(height: AfyaSpacing.s),
                            StatusChip(label: l.minutes(p.expectedMinutes.toString())),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AfyaColors.inkHint),
                    ],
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

/// One procedure: what it involves, what is needed and what the nurse must check. Plain text from the server.
class NursingProcedureScreen extends StatelessWidget {
  const NursingProcedureScreen({super.key, required this.procedure});

  final NursingProcedure procedure;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = procedure;
    Widget section(String title, String? text) =>
        text == null || text.isEmpty ? const SizedBox.shrink() : LabeledValue(label: title, value: text);
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          Text(p.summary, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: AfyaSpacing.m),
          Wrap(
            spacing: AfyaSpacing.s,
            runSpacing: AfyaSpacing.s,
            children: [
              StatusChip(label: l.minutes(p.expectedMinutes.toString()), tone: Tone.info),
              if (p.requiresPrescription) StatusChip(label: l.requiresPrescription, tone: Tone.warning),
              if (p.requiresReferral) StatusChip(label: l.requiresReferral, tone: Tone.warning),
              if (p.hasPatientItems) StatusChip(label: l.bringOwnItems, tone: Tone.warning),
            ],
          ),
          const SizedBox(height: AfyaSpacing.m),
          SoftCard(
            child: Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  section(l.procPrerequisites, p.prerequisites),
                  section(l.procExclusions, p.exclusionCriteria),
                  section(l.procEscalation, p.escalationInstructions),
                  section(l.procInfectionPrevention, p.infectionPrevention),
                  section(l.procWaste, p.wasteDisposal),
                  section(l.procAfterCare, p.postProcedureInstructions),
                ],
              ),
            ),
          ),
          if (p.items.isNotEmpty) ...[
            SectionHeader(l.procItems),
            for (final item in p.items)
              Padding(
                padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
                child: SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s, vertical: AfyaSpacing.xs),
                  child: ListTile(
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(item.note == null ? item.kind : '${item.kind}\n${item.note}'),
                    trailing: StatusChip(label: item.responsible == 'PATIENT' ? l.responsiblePatient : l.responsibleProvider),
                  ),
                ),
              ),
          ],
          const SizedBox(height: AfyaSpacing.m),
          Text(l.nursingBookingNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
