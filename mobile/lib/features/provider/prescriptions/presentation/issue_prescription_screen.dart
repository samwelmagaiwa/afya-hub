import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/prescription_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';

/// The most medicines on one prescription, and the limits of each number (docs/api/openapi-v1.yaml). The server checks
/// all of this again; the app checks it only to save a round trip.
const maxPrescriptionItems = 10;

/// Plain text only: markup characters and control characters are refused by the server (`422`).
final _unsafeText = RegExp(r'[<>\u0000-\u001F\u007F]');

bool isPlainText(String value) => !_unsafeText.hasMatch(value);

/// Issue a signed prescription in a consultation that is in progress (design 21). The patient and prescriber are not
/// sent: the server takes them from the consultation and the signed-in doctor. `Idempotency-Key` makes a retry after a
/// dropped connection return the first prescription.
class IssuePrescriptionScreen extends ConsumerStatefulWidget {
  const IssuePrescriptionScreen({super.key, required this.encounterId});

  final String encounterId;

  @override
  ConsumerState<IssuePrescriptionScreen> createState() => _IssuePrescriptionScreenState();
}

class _ItemForm {
  final medicine = TextEditingController();
  final strength = TextEditingController();
  final form = TextEditingController();
  final dose = TextEditingController();
  final frequency = TextEditingController();
  final days = TextEditingController();
  final quantity = TextEditingController();
  final unit = TextEditingController();
  final instructions = TextEditingController();
  PrescriptionRoute route = PrescriptionRoute.oral;

  void dispose() {
    for (final c in [medicine, strength, form, dose, frequency, days, quantity, unit, instructions]) {
      c.dispose();
    }
  }
}

class _IssuePrescriptionScreenState extends ConsumerState<IssuePrescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _items = <_ItemForm>[_ItemForm()];
  final _validDays = TextEditingController(text: '30');
  final _keys = IdempotencyKeys();
  bool _attest = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final i in _items) {
      i.dispose();
    }
    _validDays.dispose();
    super.dispose();
  }

  String? _text(String? v, {bool required = true, int max = 120}) {
    final l = AppLocalizations.of(context);
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? l.prescribeRequired : null;
    if (t.length > max || !isPlainText(t)) return l.prescribeText;
    return null;
  }

  String? _number(String? v, int min, int max) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n < min || n > max) return AppLocalizations.of(context).prescribeNumber;
    return null;
  }

  /// A medicine may appear once per prescription, compared without regard to case.
  String? _duplicate(int index) {
    final name = _items[index].medicine.text.trim().toLowerCase();
    if (name.isEmpty) return null;
    for (var i = 0; i < _items.length; i++) {
      if (i != index && _items[i].medicine.text.trim().toLowerCase() == name) {
        return AppLocalizations.of(context).prescribeDuplicate;
      }
    }
    return null;
  }

  List<PrescriptionItem> _collect() => [
    for (final f in _items)
      PrescriptionItem(
        medicine: f.medicine.text.trim(),
        strength: f.strength.text.trim(),
        form: f.form.text.trim(),
        route: f.route,
        dose: f.dose.text.trim(),
        frequency: f.frequency.text.trim(),
        durationDays: int.parse(f.days.text.trim()),
        quantity: int.parse(f.quantity.text.trim()),
        quantityUnit: f.unit.text.trim(),
        instructions: f.instructions.text.trim(),
      ),
  ];

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_attest) {
      setState(() => _error = l.prescribeAttestRequired);
      return;
    }
    final items = _collect();
    final validFor = int.parse(_validDays.text.trim());
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // One key for one intent: the same prescription sent again after a failure reuses it.
      final key = _keys.forRequest('${widget.encounterId}|$validFor|${items.map((i) => i.toJson()).join('|')}');
      await ref
          .read(prescriptionRepositoryProvider)
          .issue(
            encounterId: widget.encounterId,
            items: items,
            validForDays: validFor,
            confirmsNoControlledMedicine: _attest,
            idempotencyKey: key,
          );
      _keys.reset();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: l.prescribeRule, conflict: l.prescribeRule));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    int? maxLength,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
    child: TextFormField(
      controller: c,
      enabled: !_busy,
      keyboardType: keyboard,
      maxLength: maxLength,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: validator,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.prescribeTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            for (var n = 0; n < _items.length; n++) ...[
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.prescribeMedicineHeading('${n + 1}'),
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (_items.length > 1)
                          IconButton(
                            tooltip: l.prescribeRemoveMedicine,
                            onPressed: _busy ? null : () => setState(() => _items.removeAt(n).dispose()),
                            icon: const Icon(Icons.delete_outline, color: AfyaColors.danger),
                          ),
                      ],
                    ),
                    const SizedBox(height: AfyaSpacing.s),
                    _field(_items[n].medicine, l.prescribeMedicine, validator: (v) => _text(v) ?? _duplicate(n)),
                    _field(
                      _items[n].strength,
                      l.prescribeStrength,
                      validator: (v) => _text(v, required: false, max: 40),
                    ),
                    _field(_items[n].form, l.prescribeForm, validator: (v) => _text(v, required: false, max: 40)),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
                      child: DropdownButtonFormField<PrescriptionRoute>(
                        initialValue: _items[n].route,
                        decoration: InputDecoration(labelText: l.prescRoute),
                        items: [
                          for (final r in PrescriptionRoute.values.where((r) => r != PrescriptionRoute.unknown))
                            DropdownMenuItem(value: r, child: Text(r.label(l))),
                        ],
                        onChanged: _busy ? null : (r) => setState(() => _items[n].route = r ?? PrescriptionRoute.oral),
                      ),
                    ),
                    _field(_items[n].dose, l.prescribeDose, validator: (v) => _text(v, max: 80)),
                    _field(_items[n].frequency, l.prescribeFrequency, validator: (v) => _text(v, max: 80)),
                    _field(
                      _items[n].days,
                      l.prescribeDurationDays,
                      keyboard: TextInputType.number,
                      maxLength: 2,
                      validator: (v) => _number(v, 1, 90),
                    ),
                    _field(
                      _items[n].quantity,
                      l.prescribeQuantity,
                      keyboard: TextInputType.number,
                      maxLength: 4,
                      validator: (v) => _number(v, 1, 1000),
                    ),
                    _field(_items[n].unit, l.prescribeQuantityUnit, validator: (v) => _text(v, max: 20)),
                    _field(
                      _items[n].instructions,
                      l.prescribeInstructions,
                      maxLines: 2,
                      validator: (v) => _text(v, required: false, max: 300),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AfyaSpacing.s + 4),
            ],
            if (_items.length < maxPrescriptionItems)
              OutlinedButton.icon(
                onPressed: _busy ? null : () => setState(() => _items.add(_ItemForm())),
                icon: const Icon(Icons.add),
                label: Text(l.prescribeAddMedicine),
              ),
            const SizedBox(height: AfyaSpacing.m),
            _field(
              _validDays,
              l.prescribeValidFor,
              keyboard: TextInputType.number,
              maxLength: 2,
              validator: (v) => _number(v, 1, 90),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _attest,
              onChanged: _busy ? null : (v) => setState(() => _attest = v ?? false),
              title: Text(l.prescribeAttest),
            ),
            Text(
              l.prescribeRulesNote,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
            ),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.m),
            BusyButton(label: l.prescribeSubmit, busy: _busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
