import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import 'order_lines.dart';
import 'pharmacy_providers.dart';

/// One order: the pharmacy's answer, the patient's confirmation and the code that releases the medicine.
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _busy = false;
  String? _error;

  void _reload() => ref.invalidate(myOrderProvider(widget.orderId));

  Future<void> _act({
    required String title,
    required String body,
    required String action,
    required Future<PharmacyOrder> Function() send,
  }) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: title, body: body, action: action);
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await send();
      if (mounted) _reload();
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: l.odChanged, conflict: l.odChanged));
        _reload();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.odDetailTitle)),
      body: AsyncBody<PharmacyOrder>(
        value: ref.watch(myOrderProvider(widget.orderId)),
        onRetry: _reload,
        data: (o) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myOrderProvider(widget.orderId).future),
          child: ListView(padding: const EdgeInsets.all(AfyaSpacing.screen), children: _body(context, l, o)),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l, PharmacyOrder o) {
    final theme = Theme.of(context);
    final repository = ref.read(pharmacyRepositoryProvider);
    final code = o.handoverCode;
    return [
      GradientHeaderCard(
        leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44, background: Colors.white),
        title: o.pharmacyName ?? l.odPharmacy,
        subtitle: '${o.delivery ? l.odDelivery : l.odPickup} · ${Fmt.dayAndTime(context, o.createdAt)}',
      ),
      const SizedBox(height: AfyaSpacing.s),
      Align(alignment: Alignment.centerLeft, child: StatusChip(label: o.status.label(l), tone: o.status.tone)),
      if (o.rejectionReason != null) ...[
        const SizedBox(height: AfyaSpacing.s),
        InlineMessage(o.rejectionReason!.label(l), tone: Tone.warning),
      ],
      const SizedBox(height: AfyaSpacing.m),
      OrderLines(order: o),
      if (o.address != null) ...[
        const SizedBox(height: AfyaSpacing.s),
        SoftCard(child: Text('${o.address}\n${o.phone ?? ''}')),
      ],
      if (o.respondBy != null) ...[
        const SizedBox(height: AfyaSpacing.s),
        Text(l.odRespondBy(Fmt.dayAndTime(context, o.respondBy!)), style: theme.textTheme.bodySmall),
      ],
      if (code != null) ...[
        const SizedBox(height: AfyaSpacing.m),
        SoftCard(
          child: Column(
            children: [
              Text(l.odCodeTitle, style: theme.textTheme.titleSmall),
              Text(
                code,
                style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 6),
              ),
              Text(l.odCodeWarning, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
      const SizedBox(height: AfyaSpacing.m),
      if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
      if (o.status == OrderStatus.accepted) ...[
        BusyButton(
          label: l.odConfirm,
          busy: _busy,
          onPressed: () => _act(
            title: l.odConfirm,
            body: l.odConfirmBody(Fmt.tzs(context, o.totalTzs ?? 0)),
            action: l.odConfirm,
            send: () => repository.confirmOrder(o.id),
          ),
        ),
        const SizedBox(height: AfyaSpacing.s),
      ],
      if (o.status.open)
        BusyButton(
          label: l.odCancel,
          busy: _busy,
          destructive: true,
          onPressed: () => _act(
            title: l.odCancel,
            body: l.odCancelBody,
            action: l.odCancel,
            send: () => repository.cancelOrder(o.id),
          ),
        ),
    ];
  }
}
