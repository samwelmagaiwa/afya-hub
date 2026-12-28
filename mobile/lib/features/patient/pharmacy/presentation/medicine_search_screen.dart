import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../provider_discovery/data/location_service.dart';
import 'place_order_screen.dart';

String _medicineTitle(Medicine m) => '${m.ingredient} ${m.strength}${m.brand == null ? '' : ' (${m.brand})'}';

/// Find a medicine, then the pharmacies near the person that say they have it. What is typed can name a condition, so
/// it lives only in this screen: not stored, not logged, not learned by the keyboard.
class MedicineSearchScreen extends ConsumerStatefulWidget {
  const MedicineSearchScreen({super.key});

  @override
  ConsumerState<MedicineSearchScreen> createState() => _MedicineSearchScreenState();
}

class _MedicineSearchScreenState extends ConsumerState<MedicineSearchScreen> {
  final _query = TextEditingController();
  List<Medicine>? _results;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final text = _query.text.trim();
    if (text.length < 3) {
      setState(() => _error = l.phSearchHelp);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await ref.read(pharmacyRepositoryProvider).searchMedicines(text);
      if (mounted) setState(() => _results = found);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: Text(l.msTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          PrivateTextField(controller: _query, label: l.msSearchLabel, helper: l.phSearchHelp, maxLength: 60),
          BusyButton(label: l.msTitle, busy: _busy, onPressed: _search),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          if (results != null && results.isEmpty) Text(l.msNoMatch),
          for (final m in results ?? const <Medicine>[])
            CardTile(
              leading: const CircleIcon(Icons.medication_outlined, size: 44, background: Colors.white),
              title: _medicineTitle(m),
              subtitle: [
                l.msPack('${m.packSize}', m.packUnit),
                if (m.prescriptionRequired) l.msRx,
              ].join(' · '),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => MedicineAvailabilityScreen(medicine: m)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The pharmacies near the person for one medicine. The position is asked for, used once and dropped.
class MedicineAvailabilityScreen extends ConsumerStatefulWidget {
  const MedicineAvailabilityScreen({super.key, required this.medicine});

  final Medicine medicine;

  @override
  ConsumerState<MedicineAvailabilityScreen> createState() => _MedicineAvailabilityScreenState();
}

class _MedicineAvailabilityScreenState extends ConsumerState<MedicineAvailabilityScreen> {
  List<MedicineOffer>? _offers;
  bool _busy = false;
  String? _error;

  Future<void> _nearMe() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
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
        return;
      }
      final found = await ref
          .read(pharmacyRepositoryProvider)
          .availability(widget.medicine.id, latitude: place.latitude, longitude: place.longitude);
      if (mounted) setState(() => _offers = found);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final m = widget.medicine;
    final offers = _offers;
    return Scaffold(
      appBar: AppBar(title: Text(l.msTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          GradientHeaderCard(
            leading: const CircleIcon(Icons.medication_outlined, size: 44, background: Colors.white),
            title: _medicineTitle(m),
            subtitle: l.msPack('${m.packSize}', m.packUnit),
          ),
          if (m.prescriptionRequired) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(l.msRx, tone: Tone.info)],
          const SizedBox(height: AfyaSpacing.m),
          BusyButton(label: l.msNearMe, busy: _busy, onPressed: _nearMe),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          if (offers != null) ...[
            const SizedBox(height: AfyaSpacing.m),
            InlineMessage(l.msConfirmNote, tone: Tone.warning),
            const SizedBox(height: AfyaSpacing.s),
            if (offers.isEmpty) Text(l.msNoneNear),
            for (final o in offers)
              Padding(
                padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
                child: SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text('${o.address} · ${Fmt.distance(context, o.distanceKm)}'),
                      const SizedBox(height: 4),
                      Text(l.msPriceFrom(Fmt.tzs(context, o.unitPriceTzs))),
                      Text(l.msConfirmedAt(Fmt.dayAndTime(context, o.confirmedAt)), style: theme.textTheme.bodySmall),
                      if (o.stale) ...[
                        const SizedBox(height: 4),
                        StatusChip(label: l.msStale, tone: Tone.warning),
                      ],
                      const SizedBox(height: AfyaSpacing.s),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => PlaceOrderScreen(medicine: m, offer: o)),
                        ),
                        child: Text(l.odOrder),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
