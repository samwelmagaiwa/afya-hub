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
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../common/profile/presentation/profile_providers.dart';
import 'appointment_providers.dart';
import 'booked_screen.dart';
import 'slot_picker.dart';

/// Book a time with a provider (design one, screen 6; designs 14 and 15), as three steps: choose the time, give the
/// details that are needed (who it is for, a home-visit address), confirm. The middle step is skipped when there is
/// nothing to ask. The patient and provider are never sent: the server takes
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
  int _step = 0;
  String? _error;
  String? _addressError;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  bool get _isHome => _slot?.isHomeVisit == true;

  /// Checks what the details step asks for. Returns false and shows the reason when something is missing.
  bool _validateDetails() {
    final slot = _slot;
    if (slot == null) return false;
    final l = AppLocalizations.of(context);
    if (_isHome) {
      final address = _address.text.trim();
      if (address.length < 10 || address.length > 200) {
        setState(() => _addressError = l.invalidVisitAddress);
        return false;
      }
      if (slot.equipmentModel != null && !_acknowledged) {
        setState(() => _error = l.mustAcknowledgeEquipment);
        return false;
      }
    }
    setState(() {
      _addressError = null;
      _error = null;
    });
    return true;
  }

  bool _needsDetails(List<Dependant> inForce) => inForce.isNotEmpty || _isHome;

  void _next(List<Dependant> inForce) {
    if (_step == 0) {
      setState(() => _step = _needsDetails(inForce) ? 1 : 2);
    } else if (_step == 1 && _validateDetails()) {
      setState(() => _step = 2);
    }
  }

  void _back(List<Dependant> inForce) => setState(() {
    _error = null;
    _step = _step == 2 && !_needsDetails(inForce) ? 0 : _step - 1;
  });

  Future<void> _submit() async {
    final slot = _slot;
    if (slot == null) return;
    final l = AppLocalizations.of(context);
    String? address;
    if (_isHome) {
      if (!_validateDetails()) {
        setState(() => _step = 1);
        return;
      }
      address = _address.text.trim();
    }
    setState(() {
      _busy = true;
      _error = null;
      _addressError = null;
    });
    try {
      // One key for one intent: a retry after a dropped connection reuses it, so the slot is never booked twice.
      final key = _keys.forRequest('${slot.id}|${_dependantId ?? ''}|${address ?? ''}|$_acknowledged');
      final appointment = await ref
          .read(appointmentRepositoryProvider)
          .book(
            slotId: slot.id,
            idempotencyKey: key,
            dependantId: _dependantId,
            acknowledgedEquipment: _isHome ? slot.equipmentModel : null,
            visitAddress: address,
          );
      _keys.reset();
      ref.invalidate(myAppointmentsProvider);
      if (!mounted) return;
      await Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: (_) => BookedScreen(appointment: appointment)));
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
    final theme = Theme.of(context);
    final p = widget.provider;
    final dependants = ref.watch(dependantsProvider);
    final inForce = dependants.asData?.value.where((d) => d.inForce).toList() ?? const <Dependant>[];
    final slot = _slot;
    final stepLabels = [l.stepTime, l.stepDetails, l.stepConfirm];

    Widget doctorRow() => Row(
      children: [
        InitialsAvatar(name: p.displayName, radius: 28),
        const SizedBox(width: AfyaSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.displayName, style: theme.textTheme.titleMedium),
              Text(
                '${p.profession.label(l)} · ${p.facility.name}',
                style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
              ),
            ],
          ),
        ),
      ],
    );

    Widget stepBody() {
      switch (_step) {
        case 0:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              doctorRow(),
              const SizedBox(height: AfyaSpacing.l),
              SlotPicker(
                providerId: p.providerId,
                onSelected: (s) => setState(() {
                  _slot = s;
                  _acknowledged = false;
                  _error = null;
                }),
              ),
            ],
          );
        case 1:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inForce.isNotEmpty) ...[
                Text(l.bookingFor, style: theme.textTheme.titleSmall),
                const SizedBox(height: AfyaSpacing.s),
                SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s),
                  child: RadioGroup<String?>(
                    groupValue: _dependantId,
                    onChanged: (v) => setState(() => _dependantId = v),
                    child: Column(
                      children: [
                        RadioListTile<String?>(
                          contentPadding: EdgeInsets.zero,
                          value: null,
                          title: Text(l.bookingForMyself),
                        ),
                        for (final d in inForce)
                          RadioListTile<String?>(
                            contentPadding: EdgeInsets.zero,
                            value: d.id,
                            title: Text('${d.relationship.label(l)} · ${d.patientId}'),
                          ),
                      ],
                    ),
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
                  decoration: InputDecoration(
                    labelText: l.fieldVisitAddress,
                    errorText: _addressError,
                    helperText: l.visitAddressHelp,
                  ),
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
            ],
          );
        default:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (slot != null)
                SoftCard(
                  color: AfyaColors.tint,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      doctorRow(),
                      const Divider(height: AfyaSpacing.l),
                      LabeledValue(label: l.labelWhen, value: Fmt.dayAndTime(context, slot.startsAt)),
                      LabeledValue(label: l.labelService, value: '${slot.family.label(l)} · ${slot.mode.label(l)}'),
                      LabeledValue(label: l.labelFacility, value: slot.facilityName),
                    ],
                  ),
                ),
              const SizedBox(height: AfyaSpacing.m),
              Text(l.bookingNoPayment, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
            ],
          );
      }
    }

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back(inForce);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.bookingTitle),
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _step == 0 ? Navigator.of(context).maybePop() : _back(inForce),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            StepIndicator(labels: stepLabels, current: _step),
            const SizedBox(height: AfyaSpacing.l),
            stepBody(),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.m), InlineMessage(_error!)],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.s, AfyaSpacing.screen, AfyaSpacing.m),
            child: _step == 2
                ? BusyButton(label: l.bookingConfirm, busy: _busy, onPressed: slot == null ? null : _submit)
                : FilledButton(onPressed: slot == null ? null : () => _next(inForce), child: Text(l.bookingNext)),
          ),
        ),
      ),
    );
  }
}
