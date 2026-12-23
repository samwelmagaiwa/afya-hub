import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/payout_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import 'payout_providers.dart';
import 'request_payout_screen.dart';
import 'set_payout_number_screen.dart';

/// The professional's earnings: what can be withdrawn, the payout number, asking for a payout and the history. Every
/// figure is the server's, shown as given. Nothing here is stored on the phone.
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => screen));
    refreshPayouts(ref);
  }

  Future<void> _cancelChange(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(payoutRepositoryProvider).cancelPendingNumber();
      ref.invalidate(payoutAccountProvider);
      messenger.showSnackBar(SnackBar(content: Text(l.poNumberCancelled)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  Future<void> _withdraw(BuildContext context, WidgetRef ref, Payout payout) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(payoutRepositoryProvider).cancel(payout.id);
      refreshPayouts(ref);
      messenger.showSnackBar(SnackBar(content: Text(l.poWithdrawn)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, ruleViolation: l.poRuleNow))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final balance = ref.watch(payoutBalanceProvider);
    final account = ref.watch(payoutAccountProvider);
    final payouts = ref.watch(myPayoutsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.poTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          refreshPayouts(ref);
          await ref.read(payoutBalanceProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            AsyncBody<PayoutBalance>(
              value: balance,
              onRetry: () => refreshPayouts(ref),
              data: (b) => _BalanceSection(balance: b),
            ),
            SectionHeader(l.poNumberTitle),
            AsyncBody<PayoutAccount>(
              value: account,
              onRetry: () => ref.invalidate(payoutAccountProvider),
              data: (a) => _NumberSection(
                account: a,
                onSet: () => _open(context, ref, const SetPayoutNumberScreen()),
                onCancelChange: () => _cancelChange(context, ref),
              ),
            ),
            const SizedBox(height: AfyaSpacing.m),
            if (balance.hasValue && account.hasValue)
              _AskSection(
                balance: balance.requireValue,
                account: account.requireValue,
                onAsk: () => _open(
                  context,
                  ref,
                  RequestPayoutScreen(balance: balance.requireValue, destination: account.requireValue.activeNumber ?? ''),
                ),
              ),
            SectionHeader(l.poHistory),
            AsyncBody<List<Payout>>(
              value: payouts,
              onRetry: () => ref.invalidate(myPayoutsProvider),
              data: (items) => items.isEmpty
                  ? SoftCard(child: Text(l.poHistoryEmpty))
                  : Column(
                      children: [for (final p in items) _PayoutTile(payout: p, onWithdraw: () => _withdraw(context, ref, p))],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceSection extends StatelessWidget {
  const _BalanceSection({required this.balance});

  final PayoutBalance balance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget row(String label, int amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          const SizedBox(width: AfyaSpacing.s),
          Text(Fmt.tzs(context, amount), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GradientHeaderCard(
          leading: const CircleIcon(Icons.account_balance_wallet_outlined, size: 44, background: Colors.white),
          title: Fmt.tzs(context, balance.availableAmount),
          subtitle: l.poAvailable,
        ),
        const SizedBox(height: AfyaSpacing.s),
        Text(l.poAvailableNote('${balance.holdDays}'), style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
        const SizedBox(height: AfyaSpacing.s),
        SoftCard(
          child: Column(
            children: [
              row(l.poInHold('${balance.holdDays}'), balance.inHoldAmount),
              row(l.poNotCompleted, balance.notCompletedAmount),
              row(l.poDisputed, balance.disputedAmount),
              row(l.poCommitted, balance.committedAmount),
            ],
          ),
        ),
        if (balance.shortfallAmount > 0) ...[
          const SizedBox(height: AfyaSpacing.s),
          InlineMessage(l.poShortfall(Fmt.tzs(context, balance.shortfallAmount)), tone: Tone.warning),
        ],
      ],
    );
  }
}

class _NumberSection extends StatelessWidget {
  const _NumberSection({required this.account, required this.onSet, required this.onCancelChange});

  final PayoutAccount account;
  final VoidCallback onSet;
  final VoidCallback onCancelChange;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pendingAt = account.pendingEffectiveAt;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(account.hasActive ? l.poNumberActive(account.activeNumber!) : l.poNumberNone),
          if (account.hasPending) ...[
            const SizedBox(height: AfyaSpacing.s),
            InlineMessage(
              l.poNumberPending(account.pendingNumber!, pendingAt == null ? '' : Fmt.dayAndTime(context, pendingAt)),
              tone: Tone.warning,
            ),
            const SizedBox(height: AfyaSpacing.s),
            OutlinedButton(onPressed: onCancelChange, child: Text(l.poNumberCancelChange)),
          ],
          const SizedBox(height: AfyaSpacing.s),
          OutlinedButton(onPressed: onSet, child: Text(account.hasActive ? l.poNumberChange : l.poNumberSet)),
        ],
      ),
    );
  }
}

class _AskSection extends StatelessWidget {
  const _AskSection({required this.balance, required this.account, required this.onAsk});

  final PayoutBalance balance;
  final PayoutAccount account;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (balance.payoutOpen) return InlineMessage(l.poAskOpen, tone: Tone.info);
    if (!balance.destinationReady) return InlineMessage(l.poAskNeedNumber, tone: Tone.info);
    if (balance.availableAmount < balance.minimumAmount) {
      return InlineMessage(l.poAskTooLow(Fmt.tzs(context, balance.minimumAmount)), tone: Tone.info);
    }
    return FilledButton(onPressed: account.activeNumber == null ? null : onAsk, child: Text(l.poAsk));
  }
}

class _PayoutTile extends StatelessWidget {
  const _PayoutTile({required this.payout, required this.onWithdraw});

  final Payout payout;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settled = payout.settledAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    Fmt.tzs(context, payout.amount),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                StatusChip(label: payout.status.label(l), tone: payout.status.tone),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${Fmt.dayAndTime(context, payout.createdAt.toLocal())} · ${payout.destination}',
              style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
            ),
            if (payout.status == PayoutStatus.succeeded && settled != null)
              Text(l.poPaidOn(Fmt.dayAndTime(context, settled.toLocal())), style: theme.textTheme.bodySmall),
            if (payout.status.canCancel) ...[
              const SizedBox(height: AfyaSpacing.s),
              OutlinedButton(onPressed: onWithdraw, child: Text(l.poWithdraw)),
            ],
          ],
        ),
      ),
    );
  }
}
