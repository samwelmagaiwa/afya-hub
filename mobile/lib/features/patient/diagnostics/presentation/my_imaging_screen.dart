import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/diagnostics_providers.dart';
import '../../../common/diagnostics/presentation/result_views.dart';

/// The patient's imaging referrals and the reports released to them.
class MyImagingScreen extends ConsumerWidget {
  const MyImagingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.dxMyImaging)),
      body: AsyncBody<List<ImagingOrder>>(
        value: ref.watch(myImagingOrdersProvider),
        onRetry: () => ref.invalidate(myImagingOrdersProvider),
        data: (orders) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myImagingOrdersProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              if (orders.isEmpty) EmptyView(icon: Icons.image_search_outlined, title: l.dxNoImaging),
              for (final o in orders) ImagingOrderCard(order: o),
            ],
          ),
        ),
      ),
    );
  }
}
