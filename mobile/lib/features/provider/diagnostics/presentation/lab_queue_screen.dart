import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/result_views.dart';
import 'work_place_queue.dart';

/// Every read of the queue is audited by the server, so it is loaded only while this screen is open.
final _labsProvider = FutureProvider.autoDispose<List<MyPharmacy>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).myLaboratories(),
);

final labQueueProvider = FutureProvider.autoDispose.family<List<LabOrder>, String>(
  (ref, facilityId) => ref.watch(diagnosticsRepositoryProvider).labQueue(facilityId),
);

/// The work waiting at the laboratory of the signed-in person. Patients are Patient IDs.
class LabQueueScreen extends ConsumerWidget {
  const LabQueueScreen({super.key, required this.canAuthorise});

  /// Only a laboratory practitioner may authorise; the server decides again.
  final bool canAuthorise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return WorkPlaceQueue<LabOrder>(
      title: l.dxLabWork,
      noWorkplace: l.dxNoWorkplace,
      empty: l.dxQueueEmpty,
      places: _labsProvider,
      queue: (facilityId) => labQueueProvider(facilityId),
      itemTitle: (o) => l.patientReference(o.patientId),
      itemSubtitle: (context, o) => o.tests.map((t) => t.name).join(', '),
      itemStatus: (o) => (o.status.label(l), o.status.tone),
      open: (facilityId, o) => LabWorkScreen(facilityId: facilityId, orderId: o.id, canAuthorise: canAuthorise),
    );
  }
}

/// One referral at the laboratory: the specimen, then each test's result and its authorisation.
class LabWorkScreen extends ConsumerStatefulWidget {
  const LabWorkScreen({super.key, required this.facilityId, required this.orderId, required this.canAuthorise});

  final String facilityId;
  final String orderId;
  final bool canAuthorise;

  @override
  ConsumerState<LabWorkScreen> createState() => _LabWorkScreenState();
}

class _LabWorkScreenState extends ConsumerState<LabWorkScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _send(Future<Object> Function() work) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxChanged, notFound: l.dxChanged));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(labQueueProvider(widget.facilityId));
      }
    }
  }

  Future<void> _collect(LabOrder o) async {
    final l = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l.dxCollect, body: l.patientReference(o.patientId), action: l.dxCollect);
    if (ok && mounted) await _send(() => ref.read(diagnosticsRepositoryProvider).collectSpecimen(o.id));
  }

  Future<void> _reject(LabSpecimen specimen) async {
    final l = AppLocalizations.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l.dxRejectSpecimen),
        children: [
          for (final r in specimenRejections(l).entries)
            SimpleDialogOption(onPressed: () => Navigator.of(context).pop(r.key), child: Text(r.value)),
        ],
      ),
    );
    if (reason != null && mounted) {
      await _send(() => ref.read(diagnosticsRepositoryProvider).rejectSpecimen(specimen.id, reason));
    }
  }

  Future<void> _enter(LabOrder o, LabOrderTest test) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EnterResultScreen(orderId: o.id, test: test),
      ),
    );
    if (mounted) ref.invalidate(labQueueProvider(widget.facilityId));
  }

  Future<void> _authorise(LabOrder o, LabOrderTest test, int version) async {
    final l = AppLocalizations.of(context);
    // Two buttons, so that "critical" is always a deliberate answer and never a default.
    final critical = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.dxAuthorise),
        content: Text(l.dxAuthoriseBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.dxAuthoriseCritical)),
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.dxAuthoriseNormal)),
        ],
      ),
    );
    if (critical != null && mounted) {
      await _send(
        () => ref.read(diagnosticsRepositoryProvider).authoriseResult(o.id, test.testId, version, critical: critical),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.dxLabWork)),
      body: AsyncBody<List<LabOrder>>(
        value: ref.watch(labQueueProvider(widget.facilityId)),
        onRetry: () => ref.invalidate(labQueueProvider(widget.facilityId)),
        data: (orders) {
          final o = orders.where((o) => o.id == widget.orderId).firstOrNull;
          if (o == null) return EmptyView(icon: Icons.science_outlined, title: l.dxQueueEmpty);
          final waiting = o.specimens.where((s) => s.state == 'COLLECTED').firstOrNull;
          final received = o.specimens.any((s) => s.state == 'RECEIVED');
          final needsSpecimen =
              o.status == LabOrderStatus.ordered || o.status == LabOrderStatus.recollectionNeeded;
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              Text(l.patientReference(o.patientId), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AfyaSpacing.s),
              if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
              if (needsSpecimen) BusyButton(label: l.dxCollect, busy: _busy, onPressed: () => _collect(o)),
              if (waiting != null) ...[
                Text(l.dxAccession(waiting.accession)),
                const SizedBox(height: AfyaSpacing.s),
                BusyButton(
                  label: l.dxReceive,
                  busy: _busy,
                  onPressed: () => _send(() => ref.read(diagnosticsRepositoryProvider).receiveSpecimen(waiting.id)),
                ),
                TextButton(onPressed: _busy ? null : () => _reject(waiting), child: Text(l.dxRejectSpecimen)),
              ],
              const SizedBox(height: AfyaSpacing.s),
              LabOrderCard(
                order: o,
                action: !received
                    ? null
                    : (test) {
                        final r = test.result;
                        return Wrap(
                          spacing: AfyaSpacing.s,
                          children: [
                            TextButton(
                              onPressed: _busy ? null : () => _enter(o, test),
                              child: Text(r == null ? l.dxEnterResult : l.dxReplaceResult),
                            ),
                            if (widget.canAuthorise && r != null && !r.authorised)
                              FilledButton(
                                onPressed: _busy ? null : () => _authorise(o, test, r.version),
                                child: Text(l.dxAuthorise),
                              ),
                          ],
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}

Map<String, String> specimenRejections(AppLocalizations l) => {
  'HAEMOLYSED': l.dxSpecimenHaemolysed,
  'CLOTTED': l.dxSpecimenClotted,
  'INSUFFICIENT': l.dxSpecimenInsufficient,
  'WRONG_CONTAINER': l.dxSpecimenContainer,
  'MISLABELLED': l.dxSpecimenMislabelled,
  'TOO_OLD': l.dxSpecimenOld,
  'OTHER': l.dxOther,
};

Map<String, String> _labCorrections(AppLocalizations l) => {
  'ENTRY_ERROR': l.dxCorrectionEntry,
  'REPEAT_TEST': l.dxCorrectionRepeat,
  'ANALYSER_FAULT': l.dxCorrectionAnalyser,
  'SPECIMEN_PROBLEM': l.dxCorrectionSpecimen,
  'OTHER': l.dxOther,
};

class _ValueRow {
  _ValueRow([LabValue? from])
    : analyte = TextEditingController(text: from?.analyte),
      value = TextEditingController(text: from?.value),
      unit = TextEditingController(text: from?.unit),
      range = TextEditingController(text: from?.referenceRange);

  final TextEditingController analyte;
  final TextEditingController value;
  final TextEditingController unit;
  final TextEditingController range;

  bool get empty => [analyte, value, unit, range].every((c) => c.text.trim().isEmpty);

  void dispose() {
    analyte.dispose();
    value.dispose();
    unit.dispose();
    range.dispose();
  }
}

/// Type one test's values. Nothing is kept on the phone, and nothing is released until someone else authorises it.
class EnterResultScreen extends ConsumerStatefulWidget {
  const EnterResultScreen({super.key, required this.orderId, required this.test});

  final String orderId;
  final LabOrderTest test;

  @override
  ConsumerState<EnterResultScreen> createState() => _EnterResultScreenState();
}

class _EnterResultScreenState extends ConsumerState<EnterResultScreen> {
  /// The server's limit for one result.
  static const _maxValues = 40;

  final _rows = <_ValueRow>[];
  String? _correction;
  bool _busy = false;
  String? _error;

  /// Replacing an authorised result needs a reason; replacing one still waiting does not.
  bool get _correcting => widget.test.result?.authorised ?? false;

  /// Changing a result starts from the values it has, so that none is dropped or mistyped by entering them again.
  @override
  void initState() {
    super.initState();
    for (final v in widget.test.result?.values ?? const <LabValue>[]) {
      _rows.add(_ValueRow(v));
    }
    if (_rows.isEmpty) _rows.add(_ValueRow());
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    // Close the keyboard, or it covers the message saying what is missing.
    FocusManager.instance.primaryFocus?.unfocus();
    final l = AppLocalizations.of(context);
    final rows = _rows.where((r) => !r.empty).toList();
    if (rows.isEmpty || rows.any((r) => r.analyte.text.trim().isEmpty || r.value.text.trim().isEmpty)) {
      setState(() => _error = l.dxValueRequired);
      return;
    }
    if (_correcting && _correction == null) {
      setState(() => _error = l.dxReasonRequired);
      return;
    }
    String? optional(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(diagnosticsRepositoryProvider).enterResult(
        widget.orderId,
        widget.test.testId,
        [
          for (final r in rows)
            LabValue(
              analyte: r.analyte.text.trim(),
              value: r.value.text.trim(),
              unit: optional(r.unit),
              referenceRange: optional(r.range),
            ),
        ],
        correctionReason: _correcting ? _correction : null,
      );
      if (mounted) navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxResultRefused, notFound: l.dxChanged));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.test.name)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          for (final (i, row) in _rows.indexed) ...[
            PrivateTextField(key: ValueKey('analyte$i'), controller: row.analyte, label: l.dxAnalyte, maxLength: 80),
            PrivateTextField(key: ValueKey('value$i'), controller: row.value, label: l.dxValue, maxLength: 200),
            PrivateTextField(key: ValueKey('unit$i'), controller: row.unit, label: l.dxUnit, maxLength: 30),
            PrivateTextField(key: ValueKey('range$i'), controller: row.range, label: l.dxRange, maxLength: 60),
            const Divider(),
          ],
          if (_rows.length < _maxValues)
            TextButton.icon(
              onPressed: () => setState(() => _rows.add(_ValueRow())),
              icon: const Icon(Icons.add),
              label: Text(l.dxAddValue),
            ),
          if (_correcting)
            DropdownButtonFormField<String>(
              initialValue: _correction,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.dxCorrectionReason),
              items: [
                for (final r in _labCorrections(l).entries) DropdownMenuItem(value: r.key, child: Text(r.value)),
              ],
              onChanged: (v) => setState(() => _correction = v),
            ),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          BusyButton(label: l.dxSaveResult, busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
