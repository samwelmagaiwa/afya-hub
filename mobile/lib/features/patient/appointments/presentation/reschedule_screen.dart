import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import 'slot_picker.dart';

/// Move an appointment to another slot of the same provider (design 19). The old one is cancelled and a new one
/// goes to the provider for approval, so the screen says that before the person confirms.
class RescheduleScreen extends ConsumerStatefulWidget {
  const RescheduleScreen({super.key, required this.appointment});

  final Appointment appointment;

  @override
  ConsumerState<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends ConsumerState<RescheduleScreen> {
  final _keys = IdempotencyKeys();
  OpenSlot? _slot;
  bool _acknowledged = false;
  bool _busy = false;
  String? _error;

  bool get _needsAcknowledgement => _slot?.isHomeVisit == true && _slot?.equipmentModel != null;

  Future<void> _submit() async {
    final slot = _slot;
    if (slot == null) return;
    final l = AppLocalizations.of(context);
    if (_needsAcknowledgement && !_acknowledged) {
      setState(() => _error = l.mustAcknowledgeEquipment);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // The same key is reused if the request is retried after a failure, so the server never books twice.
      final key = _keys.forRequest('${widget.appointment.id}|${slot.id}|$_acknowledged');
      await ref.read(appointmentRepositoryProvider).reschedule(
            id: widget.appointment.id,
            slotId: slot.id,
            idempotencyKey: key,
            acknowledgedEquipment: _needsAcknowledgement ? slot.equipmentModel : null,
          );
      _keys.reset();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, conflict: l.slotTaken, ruleViolation: l.rescheduleRule));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = widget.appointment;
    final slot = _slot;
    return Scaffold(
      appBar: AppBar(title: Text(l.rescheduleTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          SoftCard(
            color: AfyaColors.tint,
            child: Row(
              children: [
                InitialsAvatar(name: a.providerName, radius: 26),
                const SizedBox(width: AfyaSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.providerName, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        l.rescheduleCurrent(Fmt.dayAndTime(context, a.startsAt)),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AfyaSpacing.m),
          InlineMessage(l.rescheduleExplain, tone: Tone.info),
          const SizedBox(height: AfyaSpacing.m),
          SlotPicker(
            providerId: a.providerId,
            facilityId: a.facilityId,
            mode: a.mode,
            onSelected: (s) => setState(() {
              _slot = s;
              _acknowledged = false;
              _error = null;
            }),
          ),
          if (_needsAcknowledgement) ...[
            const SizedBox(height: AfyaSpacing.m),
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _acknowledged,
                onChanged: (v) => setState(() => _acknowledged = v ?? false),
                title: Text(l.equipmentAcknowledge(slot!.equipmentModel!.label(l))),
              ),
            ),
          ],
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.l),
          BusyButton(label: l.rescheduleConfirm, busy: _busy, onPressed: slot == null ? null : _submit),
        ],
      ),
    );
  }
}
