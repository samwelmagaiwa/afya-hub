import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import 'payout_providers.dart';

/// Sets the payout number. The number is typed here, shown back once for the person to check, sent once and cleared.
/// It is never logged, stored or read back: the answer holds only masked numbers, and the server makes it active only
/// after its waiting period.
class SetPayoutNumberScreen extends ConsumerStatefulWidget {
  const SetPayoutNumberScreen({super.key});

  @override
  ConsumerState<SetPayoutNumberScreen> createState() => _SetPayoutNumberScreenState();
}

class _SetPayoutNumberScreenState extends ConsumerState<SetPayoutNumberScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _fieldError;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final typed = _controller.text.trim();
    if (!Validators.tzMobileNumber(typed)) {
      setState(() {
        _fieldError = l.poNumberInvalid;
        _error = null;
      });
      return;
    }
    setState(() => _fieldError = null);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.poNumberConfirmTitle),
        content: Text(l.poNumberConfirmBody(typed)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.poNumberConfirmYes)),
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
      final account = await ref.read(payoutRepositoryProvider).setNumber(typed);
      _controller.clear();
      ref.invalidate(payoutAccountProvider);
      if (!mounted) return;
      final when = account.pendingEffectiveAt;
      messenger.showSnackBar(
        SnackBar(content: Text(when == null ? l.poNumberSaved('') : l.poNumberSaved(Fmt.dayAndTime(context, when)))),
      );
      navigator.pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: l.poNumberRefused, conflict: l.poNumberRefused));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.poNumberTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          InlineMessage(l.poNumberWarn, tone: Tone.info),
          const SizedBox(height: AfyaSpacing.m),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.phone,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            autofillHints: const <String>[],
            maxLength: 20,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ \-]'))],
            decoration: InputDecoration(
              labelText: l.poNumberFieldLabel,
              hintText: l.poNumberFieldHint,
              errorText: _fieldError,
              counterText: '',
            ),
            onSubmitted: (_) => _save(),
          ),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          BusyButton(label: l.save, busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
