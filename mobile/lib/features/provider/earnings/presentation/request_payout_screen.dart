import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/payout_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import 'payout_input.dart';
import 'payout_providers.dart';

/// Asks to withdraw money. The request carries only the amount: the professional, the destination and the state are the
/// platform's. The limits come from the server's balance answer and only stop an obviously bad request early. Nothing
/// is sent before the person confirms, and one amount keeps one `Idempotency-Key`, so a retry cannot ask twice.
class RequestPayoutScreen extends ConsumerStatefulWidget {
  const RequestPayoutScreen({super.key, required this.balance, required this.destination});

  final PayoutBalance balance;

  /// The masked number the money will go to, as the server returned it.
  final String destination;

  @override
  ConsumerState<RequestPayoutScreen> createState() => _RequestPayoutScreenState();
}

class _RequestPayoutScreenState extends ConsumerState<RequestPayoutScreen> {
  final _controller = TextEditingController();
  final _keys = IdempotencyKeys();
  bool _busy = false;
  String? _fieldError;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final b = widget.balance;
    final amount = parsePayoutAmount(_controller.text);
    final min = Fmt.tzs(context, b.minimumAmount);
    final max = Fmt.tzs(context, b.askableMaximum);
    if (amount == null || amount < b.minimumAmount || amount > b.maximumAmount) {
      setState(() {
        _fieldError = l.poAmountInvalid(min, max);
        _error = null;
      });
      return;
    }
    if (amount > b.availableAmount) {
      setState(() {
        _fieldError = l.poAmountTooMuch(max);
        _error = null;
      });
      return;
    }
    setState(() => _fieldError = null);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.poAskConfirmTitle),
        content: Text(l.poAskConfirmBody(Fmt.tzs(context, amount), widget.destination)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.poAskSend)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      // The same amount gives the same key, so a retry after a dropped connection returns the first request.
      await ref.read(payoutRepositoryProvider).request(amount: amount, idempotencyKey: _keys.forRequest('$amount'));
      _keys.reset();
      refreshPayouts(ref);
      messenger.showSnackBar(SnackBar(content: Text(l.poAskSent)));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.poRuleNow, conflict: l.poRuleNow));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final b = widget.balance;
    return Scaffold(
      appBar: AppBar(title: Text(l.poAsk)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          InlineMessage(
            '${l.poAvailable}: ${Fmt.tzs(context, b.availableAmount)}\n${l.poNumberActive(widget.destination)}',
            tone: Tone.info,
          ),
          const SizedBox(height: AfyaSpacing.m),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,]'))],
            decoration: InputDecoration(
              labelText: l.poAmountLabel,
              helperText: l.poAmountHelp(Fmt.tzs(context, b.minimumAmount), Fmt.tzs(context, b.askableMaximum)),
              helperMaxLines: 2,
              errorText: _fieldError,
              counterText: '',
            ),
            onSubmitted: (_) => _send(),
          ),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          BusyButton(label: l.poAsk, busy: _busy, onPressed: _send),
        ],
      ),
    );
  }
}
