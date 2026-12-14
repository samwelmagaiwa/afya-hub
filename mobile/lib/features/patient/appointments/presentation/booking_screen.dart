import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../common/profile/presentation/profile_providers.dart';
import 'appointment_providers.dart';
import 'booked_screen.dart';
import 'slot_picker.dart';

/// Book a time with a provider (designs 14 and 15). The patient and provider are never sent: the server takes
/// the patient from the signed-in user and the provider and facility from the slot. A home visit also sends the
/// equipment acknowledgement and the address, which the server erases after the visit.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.provider});

  final ProviderResult provider;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _keys = IdempotencyKeys();
  final _address = TextEditingController();
  OpenSlot? _slot;
  String? _dependantId;
  bool _acknowledged = false;
  bool _busy = false;
  String? _error;
  String? _addressError;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  bool get _isHome => _slot?.isHomeVisit == true;

  Future<void> _submit() async {
    final slot = _slot;
    if (slot == null) return;
    final l = AppLocalizations.of(context);
    String? address;
    if (_isHome) {
      address = _address.text.trim();
      if (address.length < 10 || address.length > 200) {
        setState(() => _addressError = l.invalidVisitAddress);
        return;
      }
      if (slot.equipmentModel != null && !_acknowledged) {
        setState(() => _error = l.mustAcknowledgeEquipment);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
      _addressError = null;
    });
    try {
      // One key for one intent: a retry after a dropped connection reuses it, so the slot is never booked twice.
      final key = _keys.forRequest('${slot.id}|${_dependantId ?? ''}|${address ?? ''}|$_acknowledged');
      final appointment = await ref.read(appointmentRepositoryProvider).book(
            slotId: slot.id,
            idempotencyKey: key,
            dependantId: _dependantId,
            acknowledgedEquipment: _isHome ? slot.equipmentModel : null,
            visitAddress: address,
          );
      _keys.reset();
      ref.invalidate(myAppointmentsProvider);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => BookedScreen(appointment: appointment)),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, conflict: l.slotTaken, ruleViolation: l.bookingRule));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = widget.provider;
    final dependants = ref.watch(dependantsProvider);
    final inForce = dependants.asData?.value.where((d) => d.inForce).toList() ?? const <Dependant>[];
    final slot = _slot;
    return Scaffold(
      appBar: AppBar(title: Text(l.bookingTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          Row(
            children: [
              InitialsAvatar(name: p.displayName),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.displayName, style: Theme.of(context).textTheme.titleMedium),
                    Text('${p.profession.label(l)} · ${p.facility.name}'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AfyaSpacing.l),
          SlotPicker(
            providerId: p.providerId,
            onSelected: (s) => setState(() {
              _slot = s;
              _acknowledged = false;
              _error = null;
            }),
          ),
          if (inForce.isNotEmpty) ...[
            const SizedBox(height: AfyaSpacing.l),
            Text(l.bookingFor, style: Theme.of(context).textTheme.titleSmall),
            RadioGroup<String?>(
              groupValue: _dependantId,
              onChanged: (v) => setState(() => _dependantId = v),
              child: Column(
                children: [
                  RadioListTile<String?>(contentPadding: EdgeInsets.zero, value: null, title: Text(l.bookingForMyself)),
                  for (final d in inForce)
                    RadioListTile<String?>(
                      contentPadding: EdgeInsets.zero,
                      value: d.id,
                      title: Text('${d.relationship.label(l)} · ${d.patientId}'),
                    ),
                ],
              ),
            ),
          ],
          if (_isHome) ...[
            const SizedBox(height: AfyaSpacing.m),
            InlineMessage(l.homeVisitNotice, tone: Tone.info),
            const SizedBox(height: AfyaSpacing.s),
            TextField(
              controller: _address,
              maxLength: 200,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.fieldVisitAddress, errorText: _addressError, helperText: l.visitAddressHelp),
            ),
            if (slot?.equipmentModel != null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _acknowledged,
                onChanged: (v) => setState(() => _acknowledged = v ?? false),
                title: Text(l.equipmentAcknowledge(slot!.equipmentModel!.label(l))),
              ),
          ],
          if (slot != null) ...[
            const SizedBox(height: AfyaSpacing.m),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AfyaSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabeledValue(label: l.labelWhen, value: Fmt.dayAndTime(context, slot.startsAt)),
                    LabeledValue(label: l.labelService, value: '${slot.family.label(l)} · ${slot.mode.label(l)}'),
                    LabeledValue(label: l.labelFacility, value: slot.facilityName),
                  ],
                ),
              ),
            ),
          ],
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.l),
          Text(l.bookingNoPayment, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AfyaSpacing.s),
          BusyButton(label: l.bookingConfirm, busy: _busy, onPressed: slot == null ? null : _submit),
        ],
      ),
    );
  }
}
