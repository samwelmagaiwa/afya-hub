import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/diagnostics_providers.dart';
import '../../../common/diagnostics/presentation/result_views.dart';
import 'request_screen.dart';

/// The tests and imaging asked for in one consultation, for the clinician who asked. A critical result stays hidden
/// from the patient until it is acknowledged here.
class ReferralsScreen extends ConsumerStatefulWidget {
  const ReferralsScreen({super.key, required this.encounterId, required this.open});

  final String encounterId;

  /// The consultation is in progress, so new referrals can be made.
  final bool open;

  @override
  ConsumerState<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends ConsumerState<ReferralsScreen> {
  bool _busy = false;
  String? _error;

  void _reload() {
    ref.invalidate(encounterLabOrdersProvider(widget.encounterId));
    ref.invalidate(encounterImagingOrdersProvider(widget.encounterId));
  }

  Future<void> _act(String title, String body, Future<Object> Function() send) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: title, body: body, action: title);
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await send();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxChanged, conflict: l.dxChanged));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  Future<void> _request(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repository = ref.read(diagnosticsRepositoryProvider);
    final id = widget.encounterId;
    return Scaffold(
      appBar: AppBar(title: Text(l.dxReferrals)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          if (widget.open) ...[
            FilledButton.icon(
              onPressed: () => _request(RequestScreen.lab(encounterId: id)),
              icon: const Icon(Icons.science_outlined),
              label: Text(l.dxRequestLab),
            ),
            const SizedBox(height: AfyaSpacing.s),
            FilledButton.icon(
              onPressed: () => _request(RequestScreen.imaging(encounterId: id)),
              icon: const Icon(Icons.image_search_outlined),
              label: Text(l.dxRequestImaging),
            ),
          ],
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          SectionHeader(l.dxMyLab),
          AsyncBody<List<LabOrder>>(
            value: ref.watch(encounterLabOrdersProvider(id)),
            onRetry: _reload,
            data: (orders) => Column(
              children: [
                if (orders.isEmpty) Text(l.dxNoLab),
                for (final o in orders)
                  LabOrderCard(
                    order: o,
                    action: (test) {
                      final r = test.result;
                      if (r == null || !r.critical || r.acknowledged) return null;
                      return BusyButton(
                        label: l.dxAcknowledge,
                        busy: _busy,
                        onPressed: () => _act(
                          l.dxAcknowledge,
                          l.dxAcknowledgeBody,
                          () => repository.acknowledgeLab(o.id, test.testId, r.version),
                        ),
                      );
                    },
                    // The server refuses once a specimen has been received.
                    footer: o.status == LabOrderStatus.ordered || o.status == LabOrderStatus.collected
                        ? TextButton(
                            onPressed: _busy
                                ? null
                                : () => _act(l.dxCancel, l.dxCancelBody, () => repository.cancelLab(o.id)),
                            child: Text(l.dxCancel),
                          )
                        : null,
                  ),
              ],
            ),
          ),
          SectionHeader(l.dxMyImaging),
          AsyncBody<List<ImagingOrder>>(
            value: ref.watch(encounterImagingOrdersProvider(id)),
            onRetry: _reload,
            data: (orders) => Column(
              children: [
                if (orders.isEmpty) Text(l.dxNoImaging),
                for (final o in orders)
                  ImagingOrderCard(
                    order: o,
                    footer: switch (o.report) {
                      final r? when r.critical && !r.acknowledged => BusyButton(
                        label: l.dxAcknowledge,
                        busy: _busy,
                        onPressed: () => _act(
                          l.dxAcknowledge,
                          l.dxAcknowledgeBody,
                          () => repository.acknowledgeImaging(o.id, r.version),
                        ),
                      ),
                      _ when o.status == ImagingOrderStatus.ordered || o.status == ImagingOrderStatus.scheduled =>
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _act(l.dxCancel, l.dxCancelBody, () => repository.cancelImaging(o.id)),
                          child: Text(l.dxCancel),
                        ),
                      _ => null,
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
