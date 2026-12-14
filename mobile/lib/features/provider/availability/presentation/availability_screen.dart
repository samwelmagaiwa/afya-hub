import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/availability_models.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/registration/presentation/my_facilities_screen.dart';
import 'publish_availability_screen.dart';

/// The professional's own published slots for the next 60 days (the longest the API allows).
final myAvailabilityProvider = FutureProvider.autoDispose<List<ProviderSlot>>((ref) {
  final now = DateTime.now().toUtc();
  return ref.watch(availabilityRepositoryProvider).mine(from: now, to: now.add(const Duration(days: 60)));
});

/// What a professional has put on offer, and the way to withdraw an open time. A booked time cannot be withdrawn:
/// the server answers 409 and the person is told to cancel the appointment first.
class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  ConsumerState<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen> {
  final _busy = <String>{};

  Future<void> _withdraw(ProviderSlot slot) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.availWithdrawTitle),
        content: Text(l.availWithdrawBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.availWithdraw)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy.add(slot.id));
    try {
      await ref.read(availabilityRepositoryProvider).withdraw(slot.id);
      ref.invalidate(myAvailabilityProvider);
      messenger.showSnackBar(SnackBar(content: Text(l.availWithdrawDone)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(failureMessage(l, e, conflict: l.availWithdrawBooked, notFound: l.errNotFound)),
        ),
      );
      ref.invalidate(myAvailabilityProvider);
    } finally {
      if (mounted) setState(() => _busy.remove(slot.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = ref.watch(myAvailabilityProvider);
    final facilities = ref.watch(myFacilitiesProvider).asData?.value ?? const <Facility>[];
    String facilityName(String id) {
      for (final f in facilities) {
        if (f.id == id) return f.displayName;
      }
      return '';
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.availTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final published = await Navigator.of(
            context,
          ).push<bool>(MaterialPageRoute<bool>(builder: (_) => const PublishAvailabilityScreen()));
          if (published == true) ref.invalidate(myAvailabilityProvider);
        },
        icon: const Icon(Icons.add),
        label: Text(l.availPublish),
      ),
      body: AsyncBody<List<ProviderSlot>>(
        value: value,
        onRetry: () => ref.invalidate(myAvailabilityProvider),
        data: (slots) {
          final shown = slots.where((s) => s.state != SlotState.withdrawn).toList();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myAvailabilityProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.screen, AfyaSpacing.screen, 96),
              children: [
                SoftCard(
                  color: AfyaColors.tint,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleIcon(Icons.event_available_outlined, size: 44, background: Colors.white),
                      const SizedBox(width: AfyaSpacing.m),
                      Expanded(child: Text(l.availIntro)),
                    ],
                  ),
                ),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AfyaSpacing.xl),
                    child: EmptyView(title: l.availEmpty, icon: Icons.event_busy_outlined),
                  ),
                for (var i = 0; i < shown.length; i++) ...[
                  if (i == 0 || Fmt.day(context, shown[i].startsAt) != Fmt.day(context, shown[i - 1].startsAt))
                    Padding(
                      padding: const EdgeInsets.only(top: AfyaSpacing.l, bottom: AfyaSpacing.s),
                      child: Text(Fmt.day(context, shown[i].startsAt), style: theme.textTheme.titleSmall),
                    ),
                  _SlotCard(
                    slot: shown[i],
                    facility: facilityName(shown[i].facilityId),
                    busy: _busy.contains(shown[i].id),
                    onWithdraw: () => _withdraw(shown[i]),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.slot, required this.facility, required this.busy, required this.onWithdraw});

  final ProviderSlot slot;
  final String facility;
  final bool busy;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final open = slot.state == SlotState.open;
    final details = [slot.family.label(l), slot.mode.label(l), if (facility.isNotEmpty) facility].join(' · ');
    return SoftCard(
      margin: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Fmt.range(context, slot.startsAt, slot.endsAt),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(details, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: AfyaSpacing.s),
          if (open)
            busy
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: onWithdraw, child: Text(l.availWithdraw))
          else
            StatusChip(label: l.availStateBooked, tone: Tone.success),
        ],
      ),
    );
  }
}
