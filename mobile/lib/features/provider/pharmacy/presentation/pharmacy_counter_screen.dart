import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'dispense_screen.dart';

final myPharmaciesProvider = FutureProvider.autoDispose<List<MyPharmacy>>(
  (ref) => ref.watch(pharmacyRepositoryProvider).myPharmacies(),
);

/// Every read of the queue is audited by the server, so it is loaded only when asked for.
final pharmacyQueueProvider = FutureProvider.autoDispose.family<List<QueueEntry>, String>(
  (ref, facilityId) => ref.watch(pharmacyRepositoryProvider).queue(facilityId),
);

/// What is waiting at the pharmacist's counter.
class PharmacyCounterScreen extends ConsumerStatefulWidget {
  const PharmacyCounterScreen({super.key});

  @override
  ConsumerState<PharmacyCounterScreen> createState() => _PharmacyCounterScreenState();
}

class _PharmacyCounterScreenState extends ConsumerState<PharmacyCounterScreen> {
  String? _facilityId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pharmacies = ref.watch(myPharmaciesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.phCounterTitle)),
      body: AsyncBody<List<MyPharmacy>>(
        value: pharmacies,
        onRetry: () => ref.invalidate(myPharmaciesProvider),
        data: (mine) {
          if (mine.isEmpty) return EmptyView(icon: Icons.local_pharmacy_outlined, title: l.phNoPharmacy);
          final selected = mine.any((p) => p.facilityId == _facilityId) ? _facilityId! : mine.first.facilityId;
          final queue = ref.watch(pharmacyQueueProvider(selected));
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(pharmacyQueueProvider(selected).future),
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: [
                if (mine.length > 1)
                  DropdownButtonFormField<String>(
                    initialValue: selected,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.phChoosePharmacy),
                    items: [for (final p in mine) DropdownMenuItem(value: p.facilityId, child: Text(p.name))],
                    onChanged: (id) => setState(() => _facilityId = id),
                  )
                else
                  GradientHeaderCard(
                    leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44, background: Colors.white),
                    title: mine.first.name,
                    subtitle: mine.first.address,
                  ),
                const SizedBox(height: AfyaSpacing.m),
                AsyncBody<List<QueueEntry>>(
                  value: queue,
                  onRetry: () => ref.invalidate(pharmacyQueueProvider(selected)),
                  data: (items) => items.isEmpty
                      ? SoftCard(child: Text(l.phQueueEmpty))
                      : Column(
                          children: [
                            for (final e in items)
                              CardTile(
                                leading: const CircleIcon(Icons.receipt_long_outlined, size: 44, background: Colors.white),
                                title: l.patientReference(e.patientReference),
                                subtitle: '${l.prescBy(e.prescriberName)} · ${l.phQueueItems(e.itemCount)}\n'
                                    '${Fmt.dayAndTime(context, e.sharedAt)}',
                                trailing: StatusChip(label: e.status.label(l), tone: e.status.tone),
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => DispenseScreen(shareId: e.shareId)),
                                  );
                                  ref.invalidate(pharmacyQueueProvider(selected));
                                },
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
