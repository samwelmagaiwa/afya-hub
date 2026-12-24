import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/pharmacy/presentation/pharmacy_shares_screen.dart' show DispensingSummary;

final pharmacistShareProvider = FutureProvider.autoDispose.family<PharmacistShare, String>(
  (ref, id) => ref.watch(pharmacyRepositoryProvider).open(id),
);

/// The server's own rule for a batch number.
final batchNumberPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ./-]{0,39}$');

class _LineInput {
  final quantity = TextEditingController();
  final batch = TextEditingController();
  DateTime? expiry;

  bool get empty => quantity.text.trim().isEmpty && batch.text.trim().isEmpty && expiry == null;

  void clear() {
    quantity.clear();
    batch.clear();
    expiry = null;
  }

  void dispose() {
    quantity.dispose();
    batch.dispose();
  }
}

/// One shared prescription at the counter. The pharmacist states what was handed over for the server's own lines; no
/// medicine name is typed or sent, so nothing can be substituted.
class DispenseScreen extends ConsumerStatefulWidget {
  const DispenseScreen({super.key, required this.shareId});

  final String shareId;

  @override
  ConsumerState<DispenseScreen> createState() => _DispenseScreenState();
}

class _DispenseScreenState extends ConsumerState<DispenseScreen> {
  final _inputs = <int, _LineInput>{};
  final _keys = IdempotencyKeys();
  bool _counselled = false;
  bool _reviewed = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final i in _inputs.values) {
      i.dispose();
    }
    super.dispose();
  }

  _LineInput _input(int line) => _inputs.putIfAbsent(line, _LineInput.new);

  void _reload() => ref.invalidate(pharmacistShareProvider(widget.shareId));

  Future<void> _record(PharmacistShare share) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final lines = <DispensedLine>[];
    final summary = <String>[];
    for (final item in share.items.where((i) => i.remainingQuantity > 0)) {
      final input = _input(item.line);
      if (input.empty) continue;
      final quantity = int.tryParse(input.quantity.text.trim());
      final batch = input.batch.text.trim();
      final expiry = input.expiry;
      if (quantity == null ||
          quantity < 1 ||
          quantity > item.remainingQuantity ||
          !batchNumberPattern.hasMatch(batch) ||
          expiry == null) {
        setState(() => _error = l.phLineInvalid('${item.line}'));
        return;
      }
      lines.add(
        DispensedLine(line: item.line, quantity: quantity, batchNumber: batch, expiryDate: Fmt.apiDate(expiry)),
      );
      summary.add('${item.medicine}: $quantity ${item.quantityUnit} · $batch · ${Fmt.apiDate(expiry)}');
    }
    if (lines.isEmpty) {
      setState(() => _error = l.phNothingEntered);
      return;
    }
    if (!_reviewed) {
      setState(() => _error = l.phMustReview);
      return;
    }
    setState(() => _error = null);
    final ok = await confirmAction(
      context,
      title: l.phRecordTitle,
      body: l.phRecordBody(summary.join('\n')),
      action: l.phRecord,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // The same hand-over keeps the same key, so a retry after a dropped connection cannot record it twice.
      final fingerprint = '${lines.map((e) => e.toJson()).toList()}|$_counselled';
      await ref
          .read(pharmacyRepositoryProvider)
          .dispense(
            share.id,
            lines: lines,
            counselled: _counselled,
            confirmsPrescriptionReviewed: _reviewed,
            idempotencyKey: _keys.forRequest(fingerprint),
          );
      _keys.reset();
      for (final i in _inputs.values) {
        i.clear();
      }
      _counselled = false;
      _reviewed = false;
      messenger.showSnackBar(SnackBar(content: Text(l.phRecorded)));
      _reload();
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: l.phDispenseRule, conflict: l.phDispenseRule));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final reason = await showDialog<ShareRejectionReason>(context: context, builder: (context) => const _RejectDialog());
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(pharmacyRepositoryProvider).reject(widget.shareId, reason);
      messenger.showSnackBar(SnackBar(content: Text(l.phRejected)));
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.phDispenseRule));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(pharmacistShareProvider(widget.shareId));
    return Scaffold(
      appBar: AppBar(title: Text(l.phDispenseTitle)),
      body: AsyncBody<PharmacistShare>(
        value: value,
        onRetry: _reload,
        data: (s) {
          final canDispense = s.status.open && s.items.any((i) => i.remainingQuantity > 0);
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              GradientHeaderCard(
                leading: const CircleIcon(Icons.receipt_long_outlined, size: 44, background: Colors.white),
                title: l.patientReference(s.patientReference),
                subtitle: l.prescBy(s.prescriberName),
                trailing: StatusChip(label: s.status.label(l), tone: s.status.tone),
              ),
              const SizedBox(height: AfyaSpacing.s),
              Text(
                '${l.prescIssuedOn(Fmt.day(context, s.issuedAt))} · '
                '${l.prescValidUntil(Fmt.day(context, s.prescriptionExpiresAt))}',
              ),
              const SizedBox(height: AfyaSpacing.s),
              for (final item in s.items) _itemCard(l, item, canDispense),
              if (s.dispensings.isNotEmpty) ...[
                SectionHeader(l.phHandedOver),
                for (final d in s.dispensings) DispensingSummary(dispensing: d),
              ],
              if (canDispense) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _counselled,
                  onChanged: (v) => setState(() => _counselled = v ?? false),
                  title: Text(l.phCounselledLabel),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _reviewed,
                  onChanged: (v) => setState(() => _reviewed = v ?? false),
                  title: Text(l.phReviewedLabel),
                ),
              ],
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
              if (canDispense) ...[
                const SizedBox(height: AfyaSpacing.s),
                BusyButton(label: l.phRecord, busy: _busy, onPressed: () => _record(s)),
              ],
              if (s.status.open) ...[
                const SizedBox(height: AfyaSpacing.s),
                BusyButton(label: l.phReject, busy: _busy, destructive: true, onPressed: _reject),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _itemCard(AppLocalizations l, PharmacyItem item, bool canDispense) {
    final theme = Theme.of(context);
    final input = _input(item.line);
    final title = [item.medicine, ?item.strength, ?item.form].join(' · ');
    return Padding(
      key: ValueKey(item.line),
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item.line}. $title', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${item.route.label(l)} · ${item.dose} · ${item.frequency} · ${l.prescDays('${item.durationDays}')}'),
            if (item.instructions case final note? when note.isNotEmpty) Text(note, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              l.phRemaining('${item.remainingQuantity}', '${item.quantity}', item.quantityUnit),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (canDispense && item.remainingQuantity > 0) ...[
              const SizedBox(height: AfyaSpacing.s),
              TextField(
                key: Key('quantity-${item.line}'),
                controller: input.quantity,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                decoration: InputDecoration(labelText: l.phQuantityNow),
              ),
              const SizedBox(height: AfyaSpacing.s),
              PrivateTextField(
                key: Key('batch-${item.line}'),
                controller: input.batch,
                label: l.phBatch,
                maxLength: 40,
              ),
              OutlinedButton.icon(
                key: Key('expiry-${item.line}'),
                onPressed: () async {
                  final today = DateUtils.dateOnly(DateTime.now());
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: input.expiry ?? today,
                    firstDate: today,
                    lastDate: DateTime(today.year + 10),
                    helpText: l.phExpiry,
                  );
                  if (picked != null && mounted) setState(() => input.expiry = picked);
                },
                icon: const Icon(Icons.event_outlined),
                label: Text(input.expiry == null ? l.phPickExpiry : '${l.phExpiry}: ${Fmt.apiDate(input.expiry!)}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  ShareRejectionReason? _reason;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.phRejectTitle),
      content: SingleChildScrollView(
        child: RadioGroup<ShareRejectionReason>(
          groupValue: _reason,
          onChanged: (v) => setState(() => _reason = v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final r in ShareRejectionReason.sendable)
                RadioListTile<ShareRejectionReason>(contentPadding: EdgeInsets.zero, value: r, title: Text(r.label(l))),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.back)),
        FilledButton(onPressed: _reason == null ? null : () => Navigator.pop(context, _reason), child: Text(l.phReject)),
      ],
    );
  }
}
