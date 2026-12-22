import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/models/payment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../patient/appointments/presentation/appointment_providers.dart';

/// The price of an appointment, line by line, exactly as the server stored it when the appointment was booked.
/// Lines that are zero are left out. The app never adds, rounds or converts anything.
class PriceCard extends StatelessWidget {
  const PriceCard({super.key, required this.price});

  final Price price;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget line(String label, int amount, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: bold ? theme.textTheme.titleSmall : theme.textTheme.bodyMedium)),
          Text(
            Fmt.tzs(context, amount),
            style: (bold ? theme.textTheme.titleSmall : theme.textTheme.bodyMedium)?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    return SoftCard(
      child: price.isFree
          ? Row(
              children: [
                const CircleIcon(Icons.check_circle_outline, size: 40, background: Colors.white),
                const SizedBox(width: AfyaSpacing.m - 4),
                Expanded(child: Text(l.payFreeNote)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.payPriceSection, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: AfyaSpacing.s),
                if (price.serviceAmount > 0) line(l.payService, price.serviceAmount),
                if (price.travelAmount > 0) line(l.payTravel, price.travelAmount),
                if (price.consumablesAmount > 0) line(l.payConsumables, price.consumablesAmount),
                if (price.platformFeeAmount > 0) line(l.payFee, price.platformFeeAmount),
                if (price.taxAmount > 0) line(l.payTax, price.taxAmount),
                const Divider(height: AfyaSpacing.m + 4),
                line(l.payTotal, price.totalAmount, bold: true),
              ],
            ),
    );
  }
}

/// Pay for an appointment that is waiting for payment.
///
/// The request carries only the appointment: the amount is the stored price, so it cannot be changed from here. The
/// payment moves to "paid" only when the payment provider's verified callback reaches the server, so this screen
/// reads the status again every few seconds and on request. The API returns no checkout link, so the screen does not
/// invent one: it shows the real status and what the server says next.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.appointment, this.pollEvery = const Duration(seconds: 5)});

  final Appointment appointment;
  final Duration pollEvery;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _keys = IdempotencyKeys();
  Payment? _payment;
  Timer? _timer;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _pay() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // The same appointment gives the same key, so a retry after a dropped connection returns the first payment.
      final payment = await ref
          .read(paymentRepositoryProvider)
          .open(appointmentId: widget.appointment.id, idempotencyKey: _keys.forRequest(widget.appointment.id));
      if (!mounted) return;
      _show(payment);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = failureMessage(
            l,
            e,
            conflict: l.payNotAvailable,
            ruleViolation: l.payNotAvailable,
            notFound: l.payNotAvailable,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    final current = _payment;
    if (current == null) return;
    final l = AppLocalizations.of(context);
    try {
      final payment = await ref.read(paymentRepositoryProvider).get(current.id);
      if (mounted) _show(payment);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e));
    }
  }

  void _show(Payment payment) {
    setState(() {
      _payment = payment;
      _error = null;
    });
    _timer?.cancel();
    if (!payment.status.isFinal) {
      _timer = Timer.periodic(widget.pollEvery, (_) => _refresh());
    } else {
      ref.invalidate(appointmentProvider(widget.appointment.id));
      ref.invalidate(myAppointmentsProvider);
      // A failed or expired payment is finished: paying again is a new intent and needs a new key.
      if (payment.status != PaymentStatus.succeeded) _keys.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = widget.appointment;
    final p = _payment;
    final price = p?.amounts ?? a.price;
    return Scaffold(
      appBar: AppBar(title: Text(l.payTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          GradientHeaderCard(
            leading: const CircleIcon(Icons.payments_outlined, size: 44, background: Colors.white),
            title: a.providerName,
            subtitle: Fmt.dayAndTime(context, a.startsAt),
            trailing: p?.status == PaymentStatus.succeeded
                ? StatusChip(label: l.notifPaid, tone: Tone.success)
                : StatusChip(label: a.status.label(l), tone: a.status.tone),
          ),
          const SizedBox(height: AfyaSpacing.m),
          if (price != null) PriceCard(price: price),
          if (p == null && a.paymentDueAt != null) ...[
            const SizedBox(height: AfyaSpacing.s),
            InlineMessage(l.payDueBy(Fmt.dayAndTime(context, a.paymentDueAt!)), tone: Tone.warning),
          ],
          if (p != null) ...[
            const SizedBox(height: AfyaSpacing.s),
            InlineMessage(
              p.status.message(l),
              tone: p.status == PaymentStatus.pending || p.status == PaymentStatus.initiated
                  ? Tone.info
                  : p.status.tone,
            ),
            const SizedBox(height: AfyaSpacing.s),
            SoftCard(
              child: Column(
                children: [
                  DetailRow(icon: Icons.tag, label: l.payInvoice, value: p.invoiceNumber),
                  if (p.expiresAt != null && !p.status.isFinal)
                    DetailRow(
                      icon: Icons.timer_outlined,
                      label: l.payExpires,
                      value: Fmt.dayAndTime(context, p.expiresAt!),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AfyaSpacing.xs),
            Text(l.payRecordNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
            if (p.refundRequired) ...[
              const SizedBox(height: AfyaSpacing.s),
              InlineMessage(l.payRefundRequired, tone: Tone.warning),
            ],
            if (p.disputed) ...[
              const SizedBox(height: AfyaSpacing.s),
              InlineMessage(l.payDisputed, tone: Tone.warning),
            ],
            if (p.refunds.isNotEmpty) ...[
              SectionHeader(l.payRefunds),
              for (final r in p.refunds)
                Padding(
                  padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
                  child: SoftCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Fmt.tzs(context, r.amount), style: Theme.of(context).textTheme.titleSmall),
                              Text(r.reason.label(l), style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        StatusChip(label: r.status.label(l), tone: r.status.tone),
                      ],
                    ),
                  ),
                ),
            ],
          ],
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.l),
          if (p == null || p.status == PaymentStatus.failed || p.status == PaymentStatus.expired)
            if (price == null || !price.isFree)
              BusyButton(label: l.payCta, busy: _busy, onPressed: _pay)
            else
              const SizedBox.shrink()
          else if (!p.status.isFinal)
            OutlinedButton(onPressed: _refresh, child: Text(l.payCheck))
          else
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.close)),
        ],
      ),
    );
  }
}
