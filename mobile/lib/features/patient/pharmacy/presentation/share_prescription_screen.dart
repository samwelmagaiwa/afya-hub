import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/services/formatters.dart';
import '../../provider_discovery/data/discovery_repository.dart';
import '../../provider_discovery/data/location_service.dart';
import 'pharmacy_providers.dart';
import 'pharmacy_shares_screen.dart';

class _Choice {
  const _Choice(this.facilityId, this.name, this.detail);
  final String facilityId;
  final String name;
  final String detail;
}

/// Choose one pharmacy for one prescription. The lists only hold verified facilities; the server still refuses a
/// facility that does not run a pharmacy.
class SharePrescriptionScreen extends ConsumerStatefulWidget {
  const SharePrescriptionScreen({super.key, required this.prescriptionId});

  final String prescriptionId;

  @override
  ConsumerState<SharePrescriptionScreen> createState() => _SharePrescriptionScreenState();
}

class _SharePrescriptionScreenState extends ConsumerState<SharePrescriptionScreen> {
  final _query = TextEditingController();
  List<_Choice>? _results;
  bool _busy = false;
  String? _error;
  bool _conflict = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _find(Future<List<_Choice>?> Function() search) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await search();
      if (mounted && found != null) setState(() => _results = found);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The place is used for this one search and is not kept.
  Future<void> _nearMe() => _find(() async {
    final l = AppLocalizations.of(context);
    final location = await ref.read(locationServiceProvider).currentPlace();
    final place = location.place;
    if (location.outcome != LocationOutcome.ok || place == null) {
      if (mounted) {
        setState(
          () => _error = switch (location.outcome) {
            LocationOutcome.denied || LocationOutcome.deniedForever => l.locationDenied,
            LocationOutcome.serviceOff => l.locationOff,
            _ => l.locationUnavailable,
          },
        );
      }
      return null;
    }
    final result = await ref
        .read(discoveryRepositoryProvider)
        .facilities(DiscoveryQuery(place: place, service: ServiceFamily.pharmacy));
    if (!mounted) return null;
    return [
      for (final f in result.items)
        _Choice(f.id, f.name, '${f.addressText} · ${Fmt.distance(context, f.distanceKm)}'),
    ];
  });

  Future<void> _byName() async {
    final l = AppLocalizations.of(context);
    final text = _query.text.trim();
    if (text.length < 3) {
      setState(() => _error = l.phSearchHelp);
      return;
    }
    await _find(() async {
      final found = await ref.read(facilityRepositoryProvider).search(text, type: FacilityType.pharmacy);
      return [for (final f in found) _Choice(f.id, f.displayName, f.addressText)];
    });
  }

  Future<void> _share(_Choice choice) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await confirmAction(
      context,
      title: l.phShareTitle(choice.name),
      body: l.phShareBody,
      action: l.phShareYes,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _conflict = false;
    });
    try {
      await ref
          .read(pharmacyRepositoryProvider)
          .share(prescriptionId: widget.prescriptionId, facilityId: choice.facilityId);
      ref.invalidate(myPharmacySharesProvider);
      messenger.showSnackBar(SnackBar(content: Text(l.phShared)));
      await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => const PharmacySharesScreen()));
    } catch (e) {
      // A conflict means it is already at a pharmacy: say so and offer the list, where it can be taken back.
      if (mounted) {
        setState(() {
          _error = failureMessage(l, e, conflict: l.phShareConflict, ruleViolation: l.phShareRule);
          _conflict = e is ApiFailure && e.kind == FailureKind.conflict;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: Text(l.phPickTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : _nearMe,
            icon: const Icon(Icons.near_me_outlined),
            label: Text(l.phNearMe),
          ),
          const SizedBox(height: AfyaSpacing.m),
          TextField(
            controller: _query,
            maxLength: 60,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _byName(),
            decoration: InputDecoration(
              labelText: l.phSearchLabel,
              helperText: l.phSearchHelp,
              counterText: '',
              suffixIcon: IconButton(
                tooltip: l.phSearchLabel,
                onPressed: _busy ? null : _byName,
                icon: const Icon(Icons.search),
              ),
            ),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(AfyaSpacing.m), child: LinearProgressIndicator()),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          if (_conflict)
            TextButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PharmacySharesScreen())),
              child: Text(l.phTitle),
            ),
          const SizedBox(height: AfyaSpacing.m),
          if (results != null && results.isEmpty) Text(l.phNoneFound),
          for (final c in results ?? const <_Choice>[])
            CardTile(
              leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44, background: Colors.white),
              title: c.name,
              subtitle: c.detail,
              onTap: () => _share(c),
            ),
        ],
      ),
    );
  }
}
