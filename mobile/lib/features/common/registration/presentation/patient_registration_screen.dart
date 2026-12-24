import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import 'patient_id_screen.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';

/// Register as a patient (design 2 "Register", design 5 "Let's get to know you"). Sends only what
/// `POST /api/v1/patients/me` takes: the server creates the Patient ID and takes the account from the token.
class PatientRegistrationScreen extends ConsumerStatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  ConsumerState<PatientRegistrationScreen> createState() => _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState extends ConsumerState<PatientRegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birth;
  String? _language;
  bool _accepted = false;
  bool _showErrors = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // After a phone sign-in the person has just proved this number. They may still change it.
    _phone.text = ref.read(sessionManagerProvider).verifiedPhone?.display ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final session = ref.read(sessionManagerProvider);
    setState(() => _showErrors = true);
    final birthOk = _birth != null && Validators.birthDate(_birth!);
    final phone = Validators.patientPhone(_phone.text);
    if (!(_form.currentState?.validate() ?? false) || phone == null || !birthOk || !_accepted) return;
    final version = ref.read(appConfigProvider).privacyNoticeVersion;
    if (version.isEmpty) {
      setState(() => _error = l.errNotConfigured);
      return;
    }
    final language = _language ?? Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = await ref.read(accountRepositoryProvider).registerPatient(
            legalName: _name.text.trim(),
            dateOfBirth: Fmt.apiDate(_birth!),
            phone: phone,
            preferredLanguage: language == 'en' ? 'en' : 'sw',
            privacyNoticeVersion: version,
          );
      session.forgetVerifiedPhone();
      ref.invalidate(accountContextProvider);
      // The Patient ID is shown once, on top of the home route, before the person continues into the app.
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => PatientIdScreen(patientId: profile.patientId)),
        (r) => r.isFirst,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e, conflict: l.registerPatientAlready, ruleViolation: l.registerPatientRule);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final language = _language ?? Localizations.localeOf(context).languageCode;
    final version = ref.watch(appConfigProvider).privacyNoticeVersion;
    return Scaffold(
      appBar: AppBar(title: Text(l.registerPatientTitle)),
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
                    const CircleIcon(Icons.person_add_alt_1_outlined, size: 44, background: Colors.white),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(child: Text(l.registerPatientIntro)),
                  ],
                ),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(labelText: l.fieldLegalName, errorMaxLines: 5),
                validator: (v) => Validators.legalName(v ?? '') ? null : l.invalidName,
              ),
              const SizedBox(height: AfyaSpacing.m),
              DateField(
                label: l.fieldDateOfBirth,
                value: _birth,
                firstDate: DateTime(now.year - 130, now.month, now.day),
                lastDate: now.subtract(const Duration(days: 1)),
                initialDate: DateTime(now.year - 30, 1, 1),
                errorText: _showErrors && (_birth == null || !Validators.birthDate(_birth!)) ? l.invalidBirthDate : null,
                onChanged: (d) => setState(() => _birth = d),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: InputDecoration(labelText: l.fieldPhone, hintText: '+255…', errorMaxLines: 5),
                validator: (v) => Validators.patientPhone(v ?? '') == null ? l.invalidPhone : null,
              ),
              const SizedBox(height: AfyaSpacing.m),
              Text(l.fieldLanguage, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: AfyaSpacing.xs),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'sw', label: Text(l.languageSwahili)),
                  ButtonSegment(value: 'en', label: Text(l.languageEnglish)),
                ],
                selected: {language == 'en' ? 'en' : 'sw'},
                onSelectionChanged: (s) {
                  setState(() => _language = s.first);
                  ref.read(localeProvider.notifier).choose(Locale(s.first));
                },
              ),
              const SizedBox(height: AfyaSpacing.m),
              Text(l.registerPatientPrivacyExplain, style: Theme.of(context).textTheme.bodySmall),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v ?? false),
                title: Text(l.acceptPrivacyNotice(version)),
                subtitle: _showErrors && !_accepted ? Text(l.mustAcceptPrivacy, style: TextStyle(color: Theme.of(context).colorScheme.error)) : null,
              ),
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(label: l.registerPatientSubmit, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
