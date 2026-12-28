import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'order_detail_screen.dart';
import 'pharmacy_providers.dart';

/// The patient's medicine orders, newest first.
class MyOrdersScreen extends ConsumerWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.odMineTitle)),
      body: AsyncBody<List<PharmacyOrder>>(
        value: ref.watch(myOrdersProvider),
        onRetry: () => ref.invalidate(myOrdersProvider),
        data: (orders) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myOrdersProvider.future),
          child: orders.isEmpty
              ? ListView(children: [EmptyView(icon: Icons.shopping_bag_outlined, title: l.odNone)])
              : ListView(
                  padding: const EdgeInsets.all(AfyaSpacing.screen),
                  children: [
                    for (final o in orders)
                      CardTile(
                        leading: const CircleIcon(Icons.shopping_bag_outlined, size: 44, background: Colors.white),
                        title: o.pharmacyName ?? l.odPharmacy,
                        subtitle: [
                          Fmt.dayAndTime(context, o.createdAt),
                          if (o.totalTzs != null) Fmt.tzs(context, o.totalTzs!),
                        ].join(' · '),
                        trailing: StatusChip(label: o.status.label(l), tone: o.status.tone),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: o.id)),
                          );
                          ref.invalidate(myOrdersProvider);
                        },
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
