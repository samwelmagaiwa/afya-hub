import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';

/// Ask for tests or imaging: find the facility by name, then choose from what it offers.
class RequestScreen extends ConsumerStatefulWidget {
  const RequestScreen.lab({super.key, required this.encounterId}) : imaging = false;

  const RequestScreen.imaging({super.key, required this.encounterId}) : imaging = true;

  final String encounterId;
  final bool imaging;

  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  /// The server's limit for one referral.
  static const _maxTests = 10;

  final _query = TextEditingController();
  List<({String id, String name, String address})>? _facilities;
  ({String id, String name, String address})? _facility;
  List<Offering>? _offers;
  final _chosen = <String>{};
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work, {String? ruleViolation}) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: ruleViolation, notFound: l.dxNotOffered));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _search() async {
    final l = AppLocalizations.of(context);
    final text = _query.text.trim();
    if (text.length < 3) {
      setState(() => _error = l.phSearchHelp);
      return;
    }
    await _run(() async {
      final found = await ref.read(facilityRepositoryProvider).search(text);
      if (mounted) {
        setState(() {
          _facilities = [for (final f in found) (id: f.id, name: f.displayName, address: f.addressText)];
          _facility = null;
          _offers = null;
          _chosen.clear();
        });
      }
    });
  }

  Future<void> _choose(({String id, String name, String address}) facility) => _run(() async {
    final repository = ref.read(diagnosticsRepositoryProvider);
    final offers = widget.imaging
        ? await repository.imagingOfferings(facility.id)
        : await repository.labOfferings(facility.id);
    if (mounted) {
      setState(() {
        _facility = facility;
        _offers = offers;
        _chosen.clear();
      });
    }
  });

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final facility = _facility;
    if (facility == null || _chosen.isEmpty) {
      setState(() => _error = l.dxChooseOne);
      return;
    }
    final names = [for (final o in _offers!) if (_chosen.contains(o.id)) o.name].join('\n');
    final ok = await confirmAction(
      context,
      title: l.dxSendTitle(facility.name),
      body: names,
      action: l.dxSend,
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await _run(() async {
      final repository = ref.read(diagnosticsRepositoryProvider);
      if (widget.imaging) {
        await repository.requestImaging(widget.encounterId, facilityId: facility.id, examinationId: _chosen.single);
      } else {
        await repository.requestLab(widget.encounterId, facilityId: facility.id, testIds: _chosen.toList());
      }
      if (mounted) navigator.pop();
    }, ruleViolation: l.dxRequestRefused);
  }

  void _toggle(String id, bool selected) => setState(() {
    if (widget.imaging) _chosen.clear();
    if (!selected) {
      _chosen.remove(id);
    } else if (_chosen.length < _maxTests) {
      _chosen.add(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offers = _offers;
    return Scaffold(
      appBar: AppBar(title: Text(widget.imaging ? l.dxRequestImaging : l.dxRequestLab)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          TextField(
            controller: _query,
            maxLength: 60,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: widget.imaging ? l.dxCentreSearch : l.dxLabSearch,
              helperText: l.phSearchHelp,
              counterText: '',
              suffixIcon: IconButton(tooltip: l.dxSearch, onPressed: _search, icon: const Icon(Icons.search)),
            ),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(AfyaSpacing.m), child: LinearProgressIndicator()),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.s),
          if (_facility == null) ...[
            if (_facilities?.isEmpty ?? false) Text(l.phNoneFound),
            for (final f in _facilities ?? const <({String id, String name, String address})>[])
              CardTile(
                leading: const CircleIcon(Icons.business_outlined, size: 44, background: Colors.white),
                title: f.name,
                subtitle: f.address,
                onTap: () => _choose(f),
              ),
          ] else ...[
            GradientHeaderCard(
              leading: const CircleIcon(Icons.business_outlined, size: 44, background: Colors.white),
              title: _facility!.name,
              subtitle: _facility!.address,
            ),
            const SizedBox(height: AfyaSpacing.s),
            if (offers!.isEmpty) Text(l.dxNotOffered),
            for (final o in offers)
              CheckboxListTile(
                value: _chosen.contains(o.id),
                onChanged: (v) => _toggle(o.id, v ?? false),
                title: Text(o.name),
                subtitle: Text('${o.detail} · ${Fmt.tzs(context, o.priceTzs)}'),
              ),
            const SizedBox(height: AfyaSpacing.s),
            BusyButton(label: l.dxSend, busy: _busy, onPressed: _send),
          ],
        ],
      ),
    );
  }
}
