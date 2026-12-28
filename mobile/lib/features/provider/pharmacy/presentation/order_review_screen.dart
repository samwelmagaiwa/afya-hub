import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/pharmacy/presentation/order_lines.dart';
import 'dispense_screen.dart';

final orderReviewProvider = FutureProvider.autoDispose.family<PharmacyOrder, String>(
  (ref, id) => ref.watch(pharmacyRepositoryProvider).reviewOrder(id),
);

/// One order at the pharmacy: answer it, mark it ready and hand it over against the patient's code. The pharmacist
/// states quantities for the server's own lines only, so nothing can be substituted.
class OrderReviewScreen extends ConsumerStatefulWidget {
  const OrderReviewScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends ConsumerState<OrderReviewScreen> {
  final _quantities = <int, TextEditingController>{};
  final _code = TextEditingController();
  OrderRejectionReason? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _quantities.values) {
      c.dispose();
    }
    _code.dispose();
    super.dispose();
  }

  TextEditingController _quantity(OrderLine line) =>
      _quantities.putIfAbsent(line.line, () => TextEditingController(text: '${line.quantity}'));

  void _reload() => ref.invalidate(orderReviewProvider(widget.orderId));

  Future<void> _send(Future<PharmacyOrder> Function() send, {String? ruleViolation}) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await send();
      if (mounted) {
        _code.clear();
        _reload();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: ruleViolation ?? l.odChanged, conflict: l.odChanged));
        _reload();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept(PharmacyOrder o) async {
    final l = AppLocalizations.of(context);
    final answers = <int, int>{};
    for (final line in o.lines) {
      final quantity = int.tryParse(_quantity(line).text.trim());
      if (quantity == null || quantity < 0 || quantity > line.quantity) {
        setState(() => _error = l.odAnswerInvalid);
        return;
      }
      answers[line.line] = quantity;
    }
    if (answers.values.every((q) => q == 0)) {
      setState(() => _error = l.odAnswerNothing);
      return;
    }
    final ok = await confirmAction(context, title: l.odAccept, body: l.odAcceptBody, action: l.odAccept);
    if (!ok || !mounted) return;
    await _send(
      () => ref.read(pharmacyRepositoryProvider).acceptOrder(o.id, answers),
      ruleViolation: l.odAcceptRefused,
    );
  }

  Future<void> _reject(PharmacyOrder o) async {
    final l = AppLocalizations.of(context);
    final reason = _reason;
    if (reason == null) {
      setState(() => _error = l.odChooseReason);
      return;
    }
    final ok = await confirmAction(context, title: l.odReject, body: reason.label(l), action: l.odReject);
    if (!ok || !mounted) return;
    await _send(() => ref.read(pharmacyRepositoryProvider).rejectOrder(o.id, reason));
  }

  Future<void> _handOver(PharmacyOrder o) async {
    final l = AppLocalizations.of(context);
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      setState(() => _error = l.odCodeFormat);
      return;
    }
    await _send(() => ref.read(pharmacyRepositoryProvider).handOverOrder(o.id, code), ruleViolation: l.odHandoverRefused);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.odDetailTitle)),
      body: AsyncBody<PharmacyOrder>(
        value: ref.watch(orderReviewProvider(widget.orderId)),
        onRetry: _reload,
        data: (o) => ListView(padding: const EdgeInsets.all(AfyaSpacing.screen), children: _body(context, l, o)),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l, PharmacyOrder o) {
    const gap = SizedBox(height: AfyaSpacing.s);
    return [
      GradientHeaderCard(
        leading: const CircleIcon(Icons.shopping_bag_outlined, size: 44, background: Colors.white),
        title: l.patientReference(o.patientId),
        subtitle: o.delivery ? l.odDelivery : l.odPickup,
      ),
      gap,
      Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(label: o.status.label(l, forPharmacy: true), tone: o.status.tone),
      ),
      const SizedBox(height: AfyaSpacing.m),
      OrderLines(order: o),
      if (o.address != null) ...[gap, SoftCard(child: Text('${o.address}\n${o.phone ?? ''}'))],
      if (o.shareId != null) ...[
        gap,
        InlineMessage(l.odDispenseFirst, tone: Tone.info),
        gap,
        OutlinedButton(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => DispenseScreen(shareId: o.shareId!)),
            );
            _reload();
          },
          child: Text(l.odOpenPrescription),
        ),
      ],
      const SizedBox(height: AfyaSpacing.m),
      if (_error != null) ...[InlineMessage(_error!), gap],
      if (o.status == OrderStatus.submitted) ...[
        for (final line in o.lines)
          TextField(
            controller: _quantity(line),
            keyboardType: TextInputType.number,
            maxLength: 2,
            decoration: InputDecoration(labelText: l.odCanSupply('${line.medicine.ingredient} ${line.medicine.strength}')),
          ),
        BusyButton(label: l.odAccept, busy: _busy, onPressed: () => _accept(o)),
        const SizedBox(height: AfyaSpacing.m),
        DropdownButtonFormField<OrderRejectionReason>(
          initialValue: _reason,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.odRejectReason),
          items: [
            for (final r in OrderRejectionReason.sendable) DropdownMenuItem(value: r, child: Text(r.label(l))),
          ],
          onChanged: (r) => setState(() => _reason = r),
        ),
        gap,
        BusyButton(label: l.odReject, busy: _busy, destructive: true, onPressed: () => _reject(o)),
      ],
      if (o.status == OrderStatus.confirmed) ...[
        BusyButton(
          label: l.odMarkReady,
          busy: _busy,
          onPressed: () => _send(() => ref.read(pharmacyRepositoryProvider).markOrderReady(o.id)),
        ),
        const SizedBox(height: AfyaSpacing.m),
      ],
      if (o.status == OrderStatus.confirmed || o.status == OrderStatus.ready) ...[
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: l.odEnterCode),
        ),
        BusyButton(label: l.odHandOver, busy: _busy, onPressed: () => _handOver(o)),
      ],
    ];
  }
}
