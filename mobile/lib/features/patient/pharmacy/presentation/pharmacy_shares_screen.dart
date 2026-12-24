import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import 'pharmacy_providers.dart';

/// What the patient sent to pharmacies and what was handed over.
class PharmacySharesScreen extends ConsumerWidget {
  const PharmacySharesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myPharmacySharesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.phTitle)),
      body: AsyncBody<List<PharmacyShare>>(
        value: value,
        onRetry: () => ref.invalidate(myPharmacySharesProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.local_pharmacy_outlined, title: l.phEmptyTitle, message: l.phEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myPharmacySharesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s + 4),
              itemBuilder: (context, i) => _ShareCard(key: ValueKey(items[i].id), share: items[i]),
            ),
          );
        },
      ),
    );
  }
}

class _ShareCard extends ConsumerStatefulWidget {
  const _ShareCard({super.key, required this.share});

  final PharmacyShare share;

  @override
  ConsumerState<_ShareCard> createState() => _ShareCardState();
}

class _ShareCardState extends ConsumerState<_ShareCard> {
  bool _busy = false;

  Future<void> _revoke() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmAction(context, title: l.phRevokeTitle, body: l.phRevokeBody, action: l.phRevoke);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(pharmacyRepositoryProvider).revoke(widget.share.id);
      ref.invalidate(myPharmacySharesProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, ruleViolation: l.phDispenseRule))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = widget.share;
    final reason = s.rejectionReason;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleIcon(Icons.local_pharmacy_outlined, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.facilityName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      l.phSentOn(Fmt.day(context, s.sharedAt)),
                      style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                    ),
                  ],
                ),
              ),
              StatusChip(label: s.status.label(l), tone: s.status.tone),
            ],
          ),
          if (s.status.open) ...[
            const SizedBox(height: AfyaSpacing.s),
            Text(l.phOpenUntil(Fmt.dayAndTime(context, s.expiresAt)), style: theme.textTheme.bodySmall),
          ],
          if (reason != null) ...[
            const SizedBox(height: AfyaSpacing.s),
            InlineMessage(reason.label(l), tone: Tone.warning),
          ],
          if (s.dispensings.isNotEmpty) ...[
            SectionHeader(l.phHandedOver),
            for (final d in s.dispensings) DispensingSummary(dispensing: d),
          ],
          if (s.status.open) ...[
            const SizedBox(height: AfyaSpacing.s),
            BusyButton(label: l.phRevoke, busy: _busy, destructive: true, onPressed: _revoke),
          ],
        ],
      ),
    );
  }
}

/// One hand-over: who and when, then each line by its number with quantity, batch and expiry.
class DispensingSummary extends StatelessWidget {
  const DispensingSummary({super.key, required this.dispensing});

  final Dispensing dispensing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = dispensing;
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.phByPharmacist(d.pharmacistName, Fmt.dayAndTime(context, d.dispensedAt)),
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          for (final line in d.lines)
            Text(l.phLineSummary('${line.line}', '${line.quantity}', line.batchNumber, line.expiryDate)),
          if (d.counselled) Text(l.phCounselled, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
