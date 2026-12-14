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

class VisitBundle {
  const VisitBundle({required this.encounter, required this.records, required this.procedures});

  final Encounter encounter;
  final List<ClinicalRecord> records;
  final List<ProcedureRecord> procedures;
}

/// Loaded whenever the screen opens and dropped when it closes: clinical content is never cached on the phone.
final visitBundleProvider = FutureProvider.autoDispose.family<VisitBundle, String>((ref, id) async {
  final repo = ref.watch(encounterRepositoryProvider);
  final encounter = await repo.get(id);
  final records = await repo.records(id);
  final procedures = await repo.procedureRecords(id);
  return VisitBundle(encounter: encounter, records: records, procedures: procedures);
});

/// One visit with its signed records and nursing procedures (design 24). Everything the server sends here is
/// plain text and is drawn with `Text`, never as HTML. A correction shows as a later record marked "amends".
class VisitDetailScreen extends ConsumerWidget {
  const VisitDetailScreen({super.key, required this.encounterId, this.asProvider = false});

  final String encounterId;
  final bool asProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(visitBundleProvider(encounterId));
    return Scaffold(
      appBar: AppBar(title: Text(l.visitDetailTitle)),
      body: AsyncBody<VisitBundle>(
        value: value,
        onRetry: () => ref.invalidate(visitBundleProvider(encounterId)),
        data: (b) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AfyaSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            asProvider ? l.patientReference(b.encounter.subject.publicId) : b.encounter.providerName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusChip(label: b.encounter.status.label(l), tone: b.encounter.status.tone),
                      ],
                    ),
                    LabeledValue(label: l.labelWhen, value: Fmt.dayAndTime(context, b.encounter.startedAt)),
                    LabeledValue(
                      label: l.labelService,
                      value: '${b.encounter.family.label(l)} · ${b.encounter.mode.label(l)}',
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(l.recordsSection),
            if (b.records.isEmpty)
              Text(l.recordsEmpty)
            else
              for (final r in b.records) _RecordCard(record: r),
            SectionHeader(l.proceduresSection),
            if (b.procedures.isEmpty)
              Text(l.proceduresEmpty)
            else
              for (final p in b.procedures) _ProcedureCard(record: p),
          ],
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});

  final ClinicalRecord record;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AfyaSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusChip(label: record.type.label(l), tone: Tone.info),
                if (record.amendsRecordId != null) ...[
                  const SizedBox(width: AfyaSpacing.s),
                  StatusChip(label: l.recordAmends, tone: Tone.warning),
                ],
              ],
            ),
            const SizedBox(height: AfyaSpacing.s),
            // Plain text only.
            Text(record.body),
            const SizedBox(height: AfyaSpacing.s),
            Text(
              l.signedBy(record.authorName, Fmt.dayAndTime(context, record.signedAt)),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcedureCard extends StatelessWidget {
  const _ProcedureCard({required this.record});

  final ProcedureRecord record;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AfyaSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(record.procedureCode, style: Theme.of(context).textTheme.titleSmall)),
                StatusChip(label: record.outcome.label(l)),
              ],
            ),
            if (record.note.isNotEmpty) ...[const SizedBox(height: AfyaSpacing.s), Text(record.note)],
            const SizedBox(height: AfyaSpacing.s),
            Text(
              l.signedBy(record.authorName, Fmt.dayAndTime(context, record.signedAt)),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
