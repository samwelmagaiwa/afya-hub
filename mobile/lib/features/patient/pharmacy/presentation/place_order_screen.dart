import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import 'order_detail_screen.dart';
import 'pharmacy_providers.dart';

/// Order one medicine from one pharmacy. Money is paid to the pharmacy, not in the app. The address and number go to
/// that pharmacy only and are not kept here.
class PlaceOrderScreen extends ConsumerStatefulWidget {
  const PlaceOrderScreen({super.key, required this.medicine, required this.offer});

  final Medicine medicine;
  final MedicineOffer offer;

  @override
  ConsumerState<PlaceOrderScreen> createState() => _PlaceOrderScreenState();
}

class _PlaceOrderScreenState extends ConsumerState<PlaceOrderScreen> {
  final _quantity = TextEditingController(text: '1');
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _keys = IdempotencyKeys();
  bool _delivery = false;
  String? _shareId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _quantity.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _order() async {
    if (_busy) return;
    // Close the keyboard, or it covers the message saying what is wrong.
    FocusManager.instance.primaryFocus?.unfocus();
    final l = AppLocalizations.of(context);
    final needsPrescription = widget.medicine.prescriptionRequired;
    final quantity = int.tryParse(_quantity.text.trim());
    final address = _address.text.trim();
    final phone = Validators.patientPhone(_phone.text);
    final error = switch (null) {
      _ when quantity == null || quantity < 1 || quantity > 20 => l.odQuantityInvalid,
      _ when needsPrescription && _shareId == null => l.odNeedShare,
      _ when _delivery && (address.length < 10 || address.length > 200) => l.odAddressInvalid,
      _ when _delivery && phone == null => l.odPhoneInvalid,
      _ => null,
    };
    setState(() => _error = error);
    if (error != null) return;
    final ok = await confirmAction(
      context,
      title: l.odPlaceTitle,
      body: l.odPlaceBody(widget.offer.name),
      action: l.odPlace,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    try {
      final shareId = needsPrescription ? _shareId : null;
      final order = await ref
          .read(pharmacyRepositoryProvider)
          .placeOrder(
            facilityId: widget.offer.facilityId,
            medicineId: widget.medicine.id,
            quantity: quantity!,
            delivery: _delivery,
            shareId: shareId,
            address: _delivery ? address : null,
            phone: _delivery ? phone : null,
            // The same order keeps the same key, so a retry cannot place it twice.
            idempotencyKey: _keys.forRequest('$quantity|$_delivery|$shareId|$address|$phone'),
          );
      _keys.reset();
      if (mounted) {
        await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: order.id)));
      }
    } catch (e) {
      if (!mounted) return;
      final refused = e is ApiFailure && e.kind == FailureKind.ruleViolation;
      setState(
        () => _error = failureMessage(l, e, ruleViolation: refused && _delivery ? l.odRefusedDelivery : l.odRefused),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = widget.medicine;
    return Scaffold(
      appBar: AppBar(title: Text(l.odPlaceTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          GradientHeaderCard(
            leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44, background: Colors.white),
            title: widget.offer.name,
            subtitle: '${m.ingredient} ${m.strength} · ${l.msPriceFrom(Fmt.tzs(context, widget.offer.unitPriceTzs))}',
          ),
          const SizedBox(height: AfyaSpacing.m),
          InlineMessage(l.odPayNote, tone: Tone.info),
          const SizedBox(height: AfyaSpacing.m),
          TextField(
            controller: _quantity,
            keyboardType: TextInputType.number,
            maxLength: 2,
            decoration: InputDecoration(labelText: l.odQuantity, helperText: l.msPack('${m.packSize}', m.packUnit)),
          ),
          if (m.prescriptionRequired) _prescription(context, l),
          const SizedBox(height: AfyaSpacing.s),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.odPickup), icon: const Icon(Icons.storefront_outlined)),
              ButtonSegment(value: true, label: Text(l.odDelivery), icon: const Icon(Icons.delivery_dining_outlined)),
            ],
            selected: {_delivery},
            onSelectionChanged: (v) => setState(() => _delivery = v.first),
          ),
          if (_delivery) ...[
            const SizedBox(height: AfyaSpacing.m),
            PrivateTextField(controller: _address, label: l.odAddress, maxLength: 200, maxLines: 2),
            PrivateTextField(controller: _phone, label: l.odPhone, maxLength: 20, keyboardType: TextInputType.phone),
          ],
          const SizedBox(height: AfyaSpacing.m),
          if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
          BusyButton(label: l.odPlace, busy: _busy, onPressed: _order),
        ],
      ),
    );
  }

  /// Only a prescription already sent to this pharmacy, and still open there, can be used.
  Widget _prescription(BuildContext context, AppLocalizations l) {
    final shares = ref.watch(myPharmacySharesProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: shares.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => InlineMessage(failureMessage(l, e)),
        data: (all) {
          final here = [
            for (final s in all)
              if (s.facilityId == widget.offer.facilityId && s.status.open) s,
          ];
          if (here.isEmpty) return InlineMessage(l.odNeedShare, tone: Tone.warning);
          return DropdownButtonFormField<String>(
            initialValue: here.any((s) => s.id == _shareId) ? _shareId : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.odPrescription),
            items: [
              for (final s in here)
                DropdownMenuItem(value: s.id, child: Text(l.odSharedAt(Fmt.dayAndTime(context, s.sharedAt)))),
            ],
            onChanged: (id) => setState(() => _shareId = id),
          );
        },
      ),
    );
  }
}
