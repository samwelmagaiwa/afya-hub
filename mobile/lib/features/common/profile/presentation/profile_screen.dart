import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../emergency/presentation/emergency_screen.dart';
import '../../registration/presentation/my_facilities_screen.dart';
import '../../registration/presentation/professional_registration_screen.dart';
import '../../registration/presentation/professional_status_screen.dart';
import 'consents_screen.dart';
import 'dependants_screen.dart';

/// The account menu (design 21). One screen for both areas: the patient sees their Patient ID, dependants and
/// privacy choices; a professional sees the status of their application and their facilities.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.account, this.asProvider = false, this.onSwitchArea, this.switchLabel});

  final AccountContext account;
  final bool asProvider;

  /// Moves between the patient and provider areas when the person has both.
  final VoidCallback? onSwitchArea;
  final String? switchLabel;

  Future<void> _showIdentity(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Read only when asked; the server records each read. It is held in this dialog and nowhere else.
      final identity = await ref.read(accountRepositoryProvider).identity();
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.identityTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledValue(label: l.fieldLegalName, value: identity.legalName),
              LabeledValue(label: l.fieldDateOfBirth, value: Fmt.dateString(context, identity.dateOfBirth)),
              LabeledValue(label: l.fieldPhone, value: identity.phone),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close))],
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.signOutTitle),
        content: Text(l.signOutBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.signOut)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(sessionManagerProvider).signOut();
    ref.invalidate(accountContextProvider);
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final patient = account.patient;
    final professional = account.professional;
    final locale = ref.watch(localeProvider) ?? Localizations.localeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          if (patient != null && !asProvider)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AfyaSpacing.m),
                child: Row(
                  children: [
                    const CircleAvatar(radius: 28, child: Icon(Icons.person_outline, size: 30)),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.patientIdLabel, style: Theme.of(context).textTheme.labelMedium),
                          SelectableText(patient.patientId, style: Theme.of(context).textTheme.titleMedium),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l.copy,
                      icon: const Icon(Icons.copy),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: patient.patientId));
                        messenger.showSnackBar(SnackBar(content: Text(l.copied)));
                      },
                    ),
                  ],
                ),
              ),
            ),
          if (patient != null && !asProvider) ...[
            const SizedBox(height: AfyaSpacing.s),
            CardTile(
              leading: const Icon(Icons.badge_outlined),
              title: l.identityTitle,
              subtitle: l.identityHint,
              onTap: () => _showIdentity(context, ref),
            ),
            CardTile(
              leading: const Icon(Icons.family_restroom),
              title: l.dependantsTitle,
              onTap: () => _push(context, const DependantsScreen()),
            ),
            CardTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: l.consentsTitle,
              onTap: () => _push(context, const ConsentsScreen()),
            ),
          ],
          SectionHeader(l.settingsSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AfyaSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.fieldLanguage, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: AfyaSpacing.s),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'sw', label: Text(l.languageSwahili)),
                      ButtonSegment(value: 'en', label: Text(l.languageEnglish)),
                    ],
                    selected: {locale.languageCode == 'en' ? 'en' : 'sw'},
                    onSelectionChanged: (s) => ref.read(localeProvider.notifier).choose(Locale(s.first)),
                  ),
                ],
              ),
            ),
          ),
          CardTile(
            leading: const Icon(Icons.emergency_outlined),
            title: l.emergencyTitle,
            onTap: () => _push(context, const EmergencyScreen()),
          ),
          SectionHeader(l.professionalSection),
          if (professional != null)
            CardTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: l.proStatusTitle,
              onTap: () => _push(context, const ProfessionalStatusScreen()),
            )
          else
            CardTile(
              leading: const Icon(Icons.medical_services_outlined),
              title: l.professionalTitle,
              onTap: () => _push(context, const ProfessionalRegistrationScreen()),
            ),
          CardTile(
            leading: const Icon(Icons.local_hospital_outlined),
            title: l.myFacilitiesTitle,
            onTap: () => _push(context, const MyFacilitiesScreen()),
          ),
          if (onSwitchArea != null && switchLabel != null)
            CardTile(leading: const Icon(Icons.swap_horiz), title: switchLabel!, onTap: onSwitchArea),
          const SizedBox(height: AfyaSpacing.m),
          OutlinedButton.icon(
            onPressed: () => _signOut(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
          ),
          const SizedBox(height: AfyaSpacing.m),
          Center(child: Text(l.appName, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}
