import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/result_views.dart';

final criticalLabProvider = FutureProvider.autoDispose<List<LabOrder>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).criticalLabResults(),
);

final criticalImagingProvider = FutureProvider.autoDispose<List<ImagingOrder>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).criticalImagingReports(),
);

/// The clinician's critical results that nobody has acknowledged. The patient cannot read them until this is done.
class CriticalResultsScreen extends ConsumerStatefulWidget {
  const CriticalResultsScreen({super.key});

  @override
  ConsumerState<CriticalResultsScreen> createState() => _CriticalResultsScreenState();
}

class _CriticalResultsScreenState extends ConsumerState<CriticalResultsScreen> {
  bool _busy = false;
  String? _error;

  void _reload() {
    ref.invalidate(criticalLabProvider);
    ref.invalidate(criticalImagingProvider);
  }

  Future<void> _acknowledge(Future<Object> Function() send) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l.dxAcknowledge, body: l.dxAcknowledgeBody, action: l.dxAcknowledge);
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await send();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxChanged, notFound: l.dxChanged));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repository = ref.read(diagnosticsRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.dxCriticalTitle)),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
            SectionHeader(l.dxMyLab),
            AsyncBody<List<LabOrder>>(
              value: ref.watch(criticalLabProvider),
              onRetry: _reload,
              data: (orders) => Column(
                // Stretched, so that each patient reference lines up with the result under it.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (orders.isEmpty) Text(l.dxNoCritical),
                  for (final o in orders) ...[
                    Text(l.patientReference(o.patientId)),
                    LabOrderCard(
                      order: o,
                      action: (test) {
                        final r = test.result;
                        if (r == null || !r.critical || r.acknowledged) return null;
                        return BusyButton(
                          label: l.dxAcknowledge,
                          busy: _busy,
                          onPressed: () => _acknowledge(() => repository.acknowledgeLab(o.id, test.testId, r.version)),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            SectionHeader(l.dxMyImaging),
            AsyncBody<List<ImagingOrder>>(
              value: ref.watch(criticalImagingProvider),
              onRetry: _reload,
              data: (orders) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (orders.isEmpty) Text(l.dxNoCritical),
                  for (final o in orders) ...[
                    Text(l.patientReference(o.patientId)),
                    ImagingOrderCard(
                      order: o,
                      footer: switch (o.report) {
                        final r? when r.critical && !r.acknowledged => BusyButton(
                          label: l.dxAcknowledge,
                          busy: _busy,
                          onPressed: () => _acknowledge(() => repository.acknowledgeImaging(o.id, r.version)),
                        ),
                        _ => null,
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
