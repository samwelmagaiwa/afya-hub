import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';

/// Apply as a health professional, in the two steps of the API: check the registration number, then submit.
/// Authority, status and verification are never sent; a verification officer decides.
class ProfessionalRegistrationScreen extends ConsumerStatefulWidget {
  const ProfessionalRegistrationScreen({super.key});

  @override
  ConsumerState<ProfessionalRegistrationScreen> createState() => _ProfessionalRegistrationScreenState();
}

class _ProfessionalRegistrationScreenState extends ConsumerState<ProfessionalRegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _name = TextEditingController();
  final _summary = TextEditingController();
  Profession _profession = Profession.medicalPractitioner;
  Jurisdiction _jurisdiction = Jurisdiction.mainland;
  RegistryLookup? _lookup;
  bool _showErrors = false;
  bool _busy = false;
  String? _error;

  static const _professions = [
    Profession.medicalPractitioner,
    Profession.dentist,
    Profession.nurse,
    Profession.midwife,
    Profession.pharmacist,
    Profession.laboratoryPractitioner,
    Profession.laboratoryTechnician,
    Profession.radiographer,
    Profession.physiotherapist,
  ];

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _summary.dispose();
    super.dispose();
  }

  Future<void> _lookupNumber() async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    if (!Validators.registrationNumber(_number.text)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(registrationRepositoryProvider).lookupRegistration(
            profession: _profession,
            jurisdiction: _jurisdiction,
            registrationNumber: _number.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _lookup = result;
        _busy = false;
        _showErrors = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e);
      });
    }
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _showErrors = true);
    if (!(_form.currentState?.validate() ?? false) || _lookup == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(registrationRepositoryProvider).submitApplication(
            lookupId: _lookup!.lookupId,
            displayName: _name.text.trim(),
            qualificationSummary: _summary.text.trim(),
          );
      ref.invalidate(accountContextProvider);
      ref.invalidate(myProfessionalProvider);
      navigator.popUntil((r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e, notFound: l.professionalLookupExpired, conflict: l.professionalAlreadyApplied);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final step2 = _lookup != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.professionalTitle)),
      body: SafeArea(
        child: Form(
          key: _form,
          autovalidateMode: _showErrors ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              StepIndicator(labels: [l.stepRegistration, l.stepDetails], current: step2 ? 1 : 0),
              const SizedBox(height: AfyaSpacing.m),
              Text(step2 ? l.professionalStep2 : l.professionalStep1, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AfyaSpacing.s),
              SoftCard(
                color: AfyaColors.tint,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleIcon(step2 ? Icons.hourglass_top_outlined : Icons.verified_user_outlined, size: 44, background: Colors.white),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(child: Text(step2 ? l.professionalLookupDone : l.professionalIntro)),
                  ],
                ),
              ),
              const SizedBox(height: AfyaSpacing.m),
              if (!step2) ...[
                ChoiceField<Profession>(
                  label: l.fieldProfession,
                  value: _profession,
                  items: _professions,
                  labelOf: (p) => p.label(l),
                  onChanged: (v) => setState(() => _profession = v),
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
                TextFormField(
                  controller: _number,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(labelText: l.fieldRegistrationNumber),
                  validator: (v) => Validators.registrationNumber(v ?? '') ? null : l.invalidRegistrationNumber,
                ),
                const SizedBox(height: AfyaSpacing.s),
                Text(l.registrationNumberPrivacy, style: Theme.of(context).textTheme.bodySmall),
              ] else ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: l.fieldDisplayName),
                  validator: (v) => Validators.lengthBetween(v ?? '', 2, 120) ? null : l.invalidName,
                ),
                const SizedBox(height: AfyaSpacing.m),
                TextFormField(
                  controller: _summary,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l.fieldQualification),
                  validator: (v) => (v ?? '').length <= 500 ? null : l.invalidLength,
                ),
              ],
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(
                label: step2 ? l.professionalSubmit : l.professionalCheckNumber,
                busy: _busy,
                onPressed: step2 ? _submit : _lookupNumber,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final myProfessionalProvider = FutureProvider.autoDispose<Professional?>((ref) {
  return ref.watch(registrationRepositoryProvider).myProfessional();
});
