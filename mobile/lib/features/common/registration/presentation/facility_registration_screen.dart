import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';
import '../../../patient/provider_discovery/data/location_service.dart';
import 'my_facilities_screen.dart';

/// Register a facility. The caller becomes its owner on the server; the facility cannot be booked until a
/// verification officer verifies it. Sends an `Idempotency-Key` so a retry never creates a second facility.
class FacilityRegistrationScreen extends ConsumerStatefulWidget {
  const FacilityRegistrationScreen({super.key});

  @override
  ConsumerState<FacilityRegistrationScreen> createState() => _FacilityRegistrationScreenState();
}

class _FacilityRegistrationScreenState extends ConsumerState<FacilityRegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _legal = TextEditingController();
  final _trading = TextEditingController();
  final _hfr = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  final _authority = TextEditingController();
  final _licenceType = TextEditingController();
  final _licenceNumber = TextEditingController();
  final _keys = IdempotencyKeys();
  FacilityType _type = FacilityType.clinic;
  Jurisdiction _jurisdiction = Jurisdiction.mainland;
  DateTime? _validTo;
  bool _showErrors = false;
  bool _busy = false;
  String? _error;

  static const _types = [
    FacilityType.hospital,
    FacilityType.clinic,
    FacilityType.dispensary,
    FacilityType.pharmacy,
    FacilityType.laboratory,
    FacilityType.diagnosticCentre,
  ];

  @override
  void dispose() {
    for (final c in [_legal, _trading, _hfr, _address, _lat, _lon, _authority, _licenceType, _licenceNumber]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  String? _coordinate(TextEditingController c, {required bool latitude}) {
    final l = AppLocalizations.of(context);
    final v = _num(c);
    if (v == null) return l.invalidCoordinates;
    final ok = latitude ? (v >= -11.8 && v <= -0.9) : (v >= 29.3 && v <= 40.5);
    return ok ? null : l.invalidCoordinates;
  }

  Future<void> _useLocation() async {
    final l = AppLocalizations.of(context);
    final result = await ref.read(locationServiceProvider).currentPlace();
    if (!mounted) return;
    if (result.outcome == LocationOutcome.ok && result.place != null) {
      setState(() {
        _lat.text = result.place!.latitude.toStringAsFixed(5);
        _lon.text = result.place!.longitude.toStringAsFixed(5);
      });
    } else {
      setState(() => _error = l.locationUnavailable);
    }
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _showErrors = true);
    final lat = _num(_lat);
    final lon = _num(_lon);
    final licenceOk = _validTo != null && _validTo!.isAfter(DateTime.now());
    if (!(_form.currentState?.validate() ?? false) ||
        lat == null ||
        lon == null ||
        !Validators.inTanzania(lat, lon) ||
        !licenceOk) {
      return;
    }
    final validTo = Fmt.apiDate(_validTo!);
    // The same fields give the same key (a retry); changed fields give a new one.
    final key = _keys.forRequest(
      [_legal.text, _trading.text, _type.wire, _jurisdiction.wire, _hfr.text, _address.text, lat, lon, _authority.text,
        _licenceType.text, _licenceNumber.text, validTo].join('|'),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(registrationRepositoryProvider).registerFacility(
            legalName: _legal.text.trim(),
            tradingName: _trading.text.trim(),
            facilityType: _type,
            jurisdiction: _jurisdiction,
            hfrIdentifier: _hfr.text.trim(),
            addressText: _address.text.trim(),
            latitude: lat,
            longitude: lon,
            licenceAuthority: _authority.text.trim(),
            licenceType: _licenceType.text.trim(),
            licenceNumber: _licenceNumber.text.trim(),
            licenceValidTo: validTo,
            idempotencyKey: key,
          );
      _keys.reset();
      ref.invalidate(myFacilitiesProvider);
      navigator.pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.facilitySubmitted)));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e, conflict: l.facilityConflict);
      });
    }
  }

  String? _required(String? v, int min, int max) {
    final l = AppLocalizations.of(context);
    return Validators.lengthBetween(v ?? '', min, max) ? null : l.invalidLength;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l.facilityRegisterTitle)),
      body: SafeArea(
        child: Form(
          key: _form,
          autovalidateMode: _showErrors ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              SoftCard(
                color: AfyaColors.tint,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleIcon(Icons.local_hospital_outlined, size: 44, background: Colors.white),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(child: Text(l.facilityRegisterIntro)),
                  ],
                ),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _legal,
                decoration: InputDecoration(labelText: l.fieldLegalName),
                validator: (v) => _required(v, 2, 160),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(controller: _trading, decoration: InputDecoration(labelText: l.fieldTradingName)),
              const SizedBox(height: AfyaSpacing.m),
              ChoiceField<FacilityType>(
                label: l.fieldFacilityType,
                value: _type,
                items: _types,
                labelOf: (t) => t.label(l),
                onChanged: (v) => setState(() => _type = v),
              ),
              const SizedBox(height: AfyaSpacing.m),
              ChoiceField<Jurisdiction>(
                label: l.fieldJurisdiction,
                value: _jurisdiction,
                items: const [Jurisdiction.mainland, Jurisdiction.zanzibar],
                labelOf: (j) => j.label(l),
                onChanged: (v) => setState(() => _jurisdiction = v),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(controller: _hfr, decoration: InputDecoration(labelText: l.fieldHfr)),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: InputDecoration(labelText: l.fieldAddress),
                validator: (v) => _required(v, 5, 240),
              ),
              const SizedBox(height: AfyaSpacing.m),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: InputDecoration(labelText: l.fieldLatitude),
                      validator: (_) => _coordinate(_lat, latitude: true),
                    ),
                  ),
                  const SizedBox(width: AfyaSpacing.s),
                  Expanded(
                    child: TextFormField(
                      controller: _lon,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: InputDecoration(labelText: l.fieldLongitude),
                      validator: (_) => _coordinate(_lon, latitude: false),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _useLocation,
                icon: const Icon(Icons.my_location),
                label: Text(l.useMyLocation),
              ),
              const SizedBox(height: AfyaSpacing.s),
              Text(l.facilityLicenceSection, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AfyaSpacing.s),
              TextFormField(
                controller: _authority,
                decoration: InputDecoration(labelText: l.fieldLicenceAuthority),
                validator: (v) => _required(v, 1, 60),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _licenceType,
                decoration: InputDecoration(labelText: l.fieldLicenceType),
                validator: (v) => _required(v, 1, 60),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _licenceNumber,
                decoration: InputDecoration(labelText: l.fieldLicenceNumber),
                validator: (v) => _required(v, 1, 60),
              ),
              const SizedBox(height: AfyaSpacing.m),
              DateField(
                label: l.fieldLicenceValidTo,
                value: _validTo,
                firstDate: now.add(const Duration(days: 1)),
                lastDate: DateTime(now.year + 30, 12, 31),
                errorText: _showErrors && (_validTo == null || !_validTo!.isAfter(now)) ? l.invalidLicenceDate : null,
                onChanged: (d) => setState(() => _validTo = d),
              ),
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.m), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(label: l.facilitySubmit, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
