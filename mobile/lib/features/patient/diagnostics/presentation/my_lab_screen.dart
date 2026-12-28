import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/diagnostics_providers.dart';
import '../../../common/diagnostics/presentation/result_views.dart';

/// The patient's referrals for tests and the results released to them.
class MyLabScreen extends ConsumerWidget {
  const MyLabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.dxMyLab)),
      body: AsyncBody<List<LabOrder>>(
        value: ref.watch(myLabOrdersProvider),
        onRetry: () => ref.invalidate(myLabOrdersProvider),
        data: (orders) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myLabOrdersProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              if (orders.isEmpty) EmptyView(icon: Icons.science_outlined, title: l.dxNoLab),
              for (final o in orders) LabOrderCard(order: o),
            ],
          ),
        ),
      ),
    );
  }
}
