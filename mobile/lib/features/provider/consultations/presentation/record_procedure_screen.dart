import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/clinical_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/nursing_services/presentation/nursing_catalogue_screen.dart';

/// Record a nursing procedure in the consultation (design 23, provider side). `PERFORMED` needs every check that
/// applies; `DECLINED` and `ESCALATED` need a reason. The server checks all of this again and refuses a record
/// that does not meet the rules, so these checks only save a round trip.
class RecordProcedureScreen extends ConsumerStatefulWidget {
  const RecordProcedureScreen({super.key, required this.encounterId});

  final String encounterId;

  @override
  ConsumerState<RecordProcedureScreen> createState() => _RecordProcedureScreenState();
}

class _RecordProcedureScreenState extends ConsumerState<RecordProcedureScreen> {
  final _note = TextEditingController();
  final _keys = IdempotencyKeys();
  NursingProcedure? _procedure;
  NursingOutcome _outcome = NursingOutcome.performed;
  bool _suitability = false;
  bool _equipment = false;
  bool _prescription = false;
  bool _patientItems = false;
  bool _waste = false;
  bool _instructions = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _performed => _outcome == NursingOutcome.performed;

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final p = _procedure;
    if (p == null) return;
    final note = _note.text.trim();
    if (!_performed && note.isEmpty) {
      setState(() => _error = l.procedureNoteRequired);
      return;
    }
    if (_performed) {
      final missing = !_suitability ||
          !_equipment ||
          !_waste ||
          !_instructions ||
          (p.needsPrescriptionOrReferral && !_prescription) ||
          (p.hasPatientItems && !_patientItems);
      if (missing) {
        setState(() => _error = l.procedureChecksRequired);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final key = _keys.forRequest('${p.code}|${_outcome.wire}|$note|$_suitability$_equipment$_prescription$_patientItems$_waste$_instructions');
      await ref.read(encounterRepositoryProvider).recordProcedure(
            encounterId: widget.encounterId,
            procedureCode: p.code,
            outcome: _outcome,
            suitabilityChecked: _suitability,
            equipmentChecked: _equipment,
            prescriptionVerified: p.needsPrescriptionOrReferral ? _prescription : null,
            patientItemsVerified: p.hasPatientItems ? _patientItems : null,
            wasteDisposed: _waste,
            instructionsGiven: _instructions,
            note: note,
            idempotencyKey: key,
          );
      _keys.reset();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failureMessage(l, e, conflict: l.procedureConflict, ruleViolation: l.procedureRule);
        });
      }
    }
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: value,
        onChanged: (v) => setState(() => onChanged(v ?? false)),
        title: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final catalogue = ref.watch(nursingProceduresProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.procedureRecord)),
      body: AsyncBody<List<NursingProcedure>>(
        value: catalogue,
        onRetry: () => ref.invalidate(nursingProceduresProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.healing_outlined, title: l.nursingEmptyTitle, message: l.nursingEmptyBody);
          }
          final p = _procedure;
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              DropdownButtonFormField<NursingProcedure>(
                initialValue: p,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.fieldProcedure),
                items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i.name))],
                onChanged: (v) => setState(() {
                  _procedure = v;
                  _error = null;
                }),
              ),
              if (p != null) ...[
                const SizedBox(height: AfyaSpacing.m),
                Text(l.fieldOutcome, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: AfyaSpacing.xs),
                SegmentedButton<NursingOutcome>(
                  segments: [
                    for (final o in const [NursingOutcome.performed, NursingOutcome.declined, NursingOutcome.escalated])
                      ButtonSegment(value: o, label: Text(o.label(l))),
                  ],
                  selected: {_outcome},
                  onSelectionChanged: (s) => setState(() => _outcome = s.first),
                ),
                const SizedBox(height: AfyaSpacing.m),
                if (_performed) ...[
                  _check(l.checkSuitability, _suitability, (v) => _suitability = v),
                  _check(l.checkEquipment, _equipment, (v) => _equipment = v),
                  if (p.needsPrescriptionOrReferral) _check(l.checkPrescription, _prescription, (v) => _prescription = v),
                  if (p.hasPatientItems) _check(l.checkPatientItems, _patientItems, (v) => _patientItems = v),
                  _check(l.checkWaste, _waste, (v) => _waste = v),
                  _check(l.checkInstructions, _instructions, (v) => _instructions = v),
                ] else
                  Text(l.procedureReasonHint),
                const SizedBox(height: AfyaSpacing.m),
                TextField(
                  controller: _note,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: _performed ? l.fieldNoteOptional : l.fieldReason),
                ),
              ],
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(label: l.recordSign, busy: _busy, onPressed: p == null ? null : _submit),
            ],
          );
        },
      ),
    );
  }
}
