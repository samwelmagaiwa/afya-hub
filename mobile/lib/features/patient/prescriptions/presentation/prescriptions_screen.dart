import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/prescription_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/initials.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../pharmacy/presentation/share_prescription_screen.dart';

/// Loaded whenever a screen opens and dropped when it closes: prescriptions are clinical content and are never cached
/// on the phone. Every read is audited by the server.
final myPrescriptionsProvider = FutureProvider.autoDispose<List<Prescription>>(
  (ref) => ref.watch(prescriptionRepositoryProvider).mine(),
);

final prescriptionProvider = FutureProvider.autoDispose.family<Prescription, String>(
  (ref, id) => ref.watch(prescriptionRepositoryProvider).get(id),
);

final encounterPrescriptionsProvider = FutureProvider.autoDispose.family<List<Prescription>, String>(
  (ref, encounterId) => ref.watch(prescriptionRepositoryProvider).ofEncounter(encounterId),
);

/// The patient's prescriptions (designs 19 and 22), newest first, for them and for dependants they are guardian of.
/// Everything shown is plain text from the server.
class PrescriptionsScreen extends ConsumerWidget {
  const PrescriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myPrescriptionsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.prescriptionsTitle)),
      body: AsyncBody<List<Prescription>>(
        value: value,
        onRetry: () => ref.invalidate(myPrescriptionsProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(
              icon: Icons.receipt_long_outlined,
              title: l.prescriptionsEmptyTitle,
              message: l.prescriptionsEmptyBody,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myPrescriptionsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s + 4),
              itemBuilder: (context, i) => PrescriptionCard(prescription: items[i]),
            ),
          );
        },
      ),
    );
  }
}

/// One prescription in a list: status, who wrote it and when, and the medicines by name.
class PrescriptionCard extends StatelessWidget {
  const PrescriptionCard({super.key, required this.prescription, this.asProvider = false});

  final Prescription prescription;
  final bool asProvider;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = prescription;
    return SoftCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PrescriptionDetailScreen(prescriptionId: p.id, asProvider: asProvider),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleIcon(Icons.receipt_long_outlined, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asProvider ? l.patientReference(p.patientReference) : l.prescBy(p.prescriberName),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      l.prescIssuedOn(Fmt.day(context, p.issuedAt)),
                      style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                    ),
                  ],
                ),
              ),
              StatusChip(label: p.status.label(l), tone: p.status.tone),
            ],
          ),
          const SizedBox(height: AfyaSpacing.s + 2),
          // Plain text only: the server's words are never rendered as markup.
          Text(
            p.items.map((i) => i.strength == null ? i.medicine : '${i.medicine} ${i.strength}').join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            p.status == PrescriptionStatus.cancelled && p.cancelledAt != null
                ? l.prescCancelledOn(Fmt.day(context, p.cancelledAt!))
                : l.prescValidUntil(Fmt.day(context, p.expiresAt)),
            style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// One prescription with every medicine. Only its prescriber sees the cancel action, and only while it is active; the
/// server checks that again.
class PrescriptionDetailScreen extends ConsumerStatefulWidget {
  const PrescriptionDetailScreen({super.key, required this.prescriptionId, this.asProvider = false});

  final String prescriptionId;
  final bool asProvider;

  @override
  ConsumerState<PrescriptionDetailScreen> createState() => _PrescriptionDetailScreenState();
}

class _PrescriptionDetailScreenState extends ConsumerState<PrescriptionDetailScreen> {
  bool _busy = false;

  Future<void> _cancel() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reason = await showDialog<PrescriptionCancellationReason>(
      context: context,
      builder: (context) => _CancelDialog(),
    );
    if (reason == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(prescriptionRepositoryProvider).cancel(widget.prescriptionId, reason: reason);
      ref.invalidate(prescriptionProvider(widget.prescriptionId));
      ref.invalidate(myPrescriptionsProvider);
      ref.invalidate(encounterPrescriptionsProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, ruleViolation: l.prescCancelRule))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(prescriptionProvider(widget.prescriptionId));
    return Scaffold(
      appBar: AppBar(title: Text(l.prescDetailTitle)),
      body: AsyncBody<Prescription>(
        value: value,
        onRetry: () => ref.invalidate(prescriptionProvider(widget.prescriptionId)),
        data: (p) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            PersonBanner(
              initials: initialsOf(p.prescriberName),
              title: p.prescriberName,
              lines: [l.prescIssuedOn(Fmt.day(context, p.issuedAt)), l.prescValidUntil(Fmt.day(context, p.expiresAt))],
              footer: StatusChip(label: p.status.label(l), tone: p.status.tone),
            ),
            const SizedBox(height: AfyaSpacing.m),
            SoftCard(
              child: Column(
                children: [
                  DetailRow(icon: Icons.badge_outlined, label: l.prescPatientRef, value: p.patientReference),
                  if (p.cancelledAt != null)
                    DetailRow(
                      icon: Icons.event_busy_outlined,
                      label: l.prescCancelledOn(Fmt.day(context, p.cancelledAt!)),
                      value: (p.cancellationReason ?? PrescriptionCancellationReason.unknown).label(l),
                    ),
                ],
              ),
            ),
            SectionHeader(l.prescMedicineCount('${p.items.length}')),
            for (final item in p.items) _ItemCard(item: item),
            const SizedBox(height: AfyaSpacing.s),
            Text(l.prescSignedNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
            // The patient chooses where to take it; the server checks ownership and the pharmacy again.
            if (!widget.asProvider && p.status == PrescriptionStatus.active) ...[
              const SizedBox(height: AfyaSpacing.l),
              FilledButton.icon(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => SharePrescriptionScreen(prescriptionId: p.id))),
                icon: const Icon(Icons.local_pharmacy_outlined),
                label: Text(l.phSend),
              ),
            ],
            if (widget.asProvider && p.status == PrescriptionStatus.active) ...[
              const SizedBox(height: AfyaSpacing.l),
              BusyButton(label: l.prescCancelAction, busy: _busy, destructive: true, onPressed: _cancel),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});

  final PrescriptionItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = [item.medicine, ?item.strength, ?item.form].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleIcon(Icons.medication_outlined, size: 40, background: Colors.white),
                const SizedBox(width: AfyaSpacing.m - 4),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: AfyaSpacing.s),
            DetailRow(icon: Icons.alt_route, label: l.prescRoute, value: item.route.label(l)),
            DetailRow(icon: Icons.colorize_outlined, label: l.prescDose, value: item.dose),
            DetailRow(icon: Icons.repeat, label: l.prescFrequency, value: item.frequency),
            DetailRow(icon: Icons.timelapse, label: l.prescDuration, value: l.prescDays('${item.durationDays}')),
            DetailRow(
              icon: Icons.inventory_2_outlined,
              label: l.prescQuantity,
              value: '${item.quantity} ${item.quantityUnit}',
            ),
            if (item.instructions != null && item.instructions!.isNotEmpty)
              DetailRow(icon: Icons.notes_outlined, label: l.prescInstructions, value: item.instructions!),
          ],
        ),
      ),
    );
  }
}

class _CancelDialog extends StatefulWidget {
  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  PrescriptionCancellationReason? _reason;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.prescCancelTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.prescCancelBody),
          const SizedBox(height: AfyaSpacing.s),
          RadioGroup<PrescriptionCancellationReason>(
            groupValue: _reason,
            onChanged: (v) => setState(() => _reason = v),
            child: Column(
              children: [
                // Only the reasons a prescriber may send: `REPLACED` belongs to the server.
                for (final r in PrescriptionCancellationReason.sendable)
                  RadioListTile<PrescriptionCancellationReason>(
                    contentPadding: EdgeInsets.zero,
                    value: r,
                    title: Text(r.label(l)),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.back)),
        FilledButton(
          onPressed: _reason == null ? null : () => Navigator.pop(context, _reason),
          child: Text(l.prescCancelAction),
        ),
      ],
    );
  }
}

/// The prescriptions of one consultation, as a section of its screen. Read for the prescriber and the patient (or
/// guardian); for anyone else the server answers 404 and the section says nothing rather than failing the screen.
class EncounterPrescriptions extends ConsumerWidget {
  const EncounterPrescriptions({super.key, required this.encounterId, this.asProvider = false});

  final String encounterId;
  final bool asProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(encounterPrescriptionsProvider(encounterId));
    return value.when(
      loading: () => const Padding(padding: EdgeInsets.all(AfyaSpacing.m), child: LinearProgressIndicator()),
      error: (e, _) => InlineMessage(failureMessage(l, e)),
      data: (items) => items.isEmpty
          ? Text(l.prescriptionsEmptyTitle)
          : Column(
              children: [
                for (final p in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
                    child: PrescriptionCard(prescription: p, asProvider: asProvider),
                  ),
              ],
            ),
    );
  }
}
