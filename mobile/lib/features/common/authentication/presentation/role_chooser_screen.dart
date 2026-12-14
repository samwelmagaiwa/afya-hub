import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../emergency/presentation/emergency_screen.dart';
import '../../registration/presentation/facility_registration_screen.dart';
import '../../registration/presentation/patient_registration_screen.dart';
import '../../registration/presentation/professional_registration_screen.dart';

/// Shown to a signed-in person who has no patient record and no professional application yet.
class RoleChooserScreen extends ConsumerWidget {
  const RoleChooserScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.roleTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            Text(l.roleSubtitle, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: AfyaSpacing.m),
            CardTile(
              leading: const Icon(Icons.person_outline),
              title: l.roleAsPatient,
              subtitle: l.roleAsPatientHint,
              onTap: () => _open(context, const PatientRegistrationScreen()),
            ),
            const SizedBox(height: AfyaSpacing.s),
            CardTile(
              leading: const Icon(Icons.medical_services_outlined),
              title: l.roleAsProfessional,
              subtitle: l.roleAsProfessionalHint,
              onTap: () => _open(context, const ProfessionalRegistrationScreen()),
            ),
            const SizedBox(height: AfyaSpacing.s),
            CardTile(
              leading: const Icon(Icons.local_hospital_outlined),
              title: l.roleAsFacility,
              subtitle: l.roleAsFacilityHint,
              onTap: () => _open(context, const FacilityRegistrationScreen()),
            ),
            const SizedBox(height: AfyaSpacing.l),
            TextButton.icon(
              onPressed: () => _open(context, const EmergencyScreen()),
              icon: const Icon(Icons.emergency_outlined),
              label: Text(l.emergencyHelp),
            ),
            TextButton(
              onPressed: () => ref.read(sessionManagerProvider).signOut(),
              child: Text(l.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
