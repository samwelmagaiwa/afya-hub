import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'order_review_screen.dart';
import 'pharmacy_counter_screen.dart';

/// Every read of the queue is audited by the server, so it is loaded only when asked for.
final orderQueueProvider = FutureProvider.autoDispose.family<List<PharmacyOrder>, String>(
  (ref, facilityId) => ref.watch(pharmacyRepositoryProvider).orderQueue(facilityId),
);

/// Orders waiting at the pharmacist's pharmacy. No medicine is named until one is opened.
class PharmacyOrdersScreen extends ConsumerStatefulWidget {
  const PharmacyOrdersScreen({super.key});

  @override
  ConsumerState<PharmacyOrdersScreen> createState() => _PharmacyOrdersScreenState();
}

class _PharmacyOrdersScreenState extends ConsumerState<PharmacyOrdersScreen> {
  String? _facilityId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.odQueueTitle)),
      body: AsyncBody<List<MyPharmacy>>(
        value: ref.watch(myPharmaciesProvider),
        onRetry: () => ref.invalidate(myPharmaciesProvider),
        data: (mine) {
          if (mine.isEmpty) return EmptyView(icon: Icons.local_pharmacy_outlined, title: l.phNoPharmacy);
          final selected = mine.any((p) => p.facilityId == _facilityId) ? _facilityId! : mine.first.facilityId;
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(orderQueueProvider(selected).future),
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: [
                if (mine.length > 1) ...[
                  DropdownButtonFormField<String>(
                    initialValue: selected,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.phChoosePharmacy),
                    items: [for (final p in mine) DropdownMenuItem(value: p.facilityId, child: Text(p.name))],
                    onChanged: (id) => setState(() => _facilityId = id),
                  ),
                  const SizedBox(height: AfyaSpacing.m),
                ],
                AsyncBody<List<PharmacyOrder>>(
                  value: ref.watch(orderQueueProvider(selected)),
                  onRetry: () => ref.invalidate(orderQueueProvider(selected)),
                  data: (orders) => orders.isEmpty
                      ? SoftCard(child: Text(l.odQueueEmpty))
                      : Column(
                          children: [
                            for (final o in orders)
                              CardTile(
                                leading: const CircleIcon(Icons.shopping_bag_outlined, size: 44, background: Colors.white),
                                title: l.patientReference(o.patientId),
                                subtitle: '${o.delivery ? l.odDelivery : l.odPickup} · ${l.phQueueItems(o.lines.length)}\n'
                                    '${Fmt.dayAndTime(context, o.createdAt)}',
                                trailing: StatusChip(label: o.status.label(l, forPharmacy: true), tone: o.status.tone),
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => OrderReviewScreen(orderId: o.id)),
                                  );
                                  ref.invalidate(orderQueueProvider(selected));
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
