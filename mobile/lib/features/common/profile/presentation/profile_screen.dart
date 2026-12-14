import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../../patient/appointments/presentation/my_appointments_screen.dart';
import '../../../patient/consultations/presentation/medical_records_screen.dart';
import '../../emergency/presentation/emergency_screen.dart';
import '../../registration/presentation/my_facilities_screen.dart';
import '../../registration/presentation/professional_registration_screen.dart';
import '../../registration/presentation/professional_status_screen.dart';
import 'consents_screen.dart';
import 'dependants_screen.dart';

/// The account menu (design one, screen 12). One screen for both areas: the patient sees their Patient ID, dependants and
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
          if (patient != null && !asProvider) ...[
            SoftCard(
              color: AfyaColors.tint,
              padding: const EdgeInsets.fromLTRB(AfyaSpacing.m - 4, AfyaSpacing.s, AfyaSpacing.xs, AfyaSpacing.s),
              child: Row(
                children: [
                  const CircleIcon(Icons.person_outline, size: 48, background: Colors.white),
                  const SizedBox(width: AfyaSpacing.m - 4),
                  Expanded(
                    child: SelectableText(
                      '${l.patientIdLabel}: ${patient.patientId}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: l.copy,
                    icon: const Icon(Icons.copy, size: 18, color: AfyaColors.primary),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await Clipboard.setData(ClipboardData(text: patient.patientId));
                      messenger.showSnackBar(SnackBar(content: Text(l.copied)));
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AfyaSpacing.s),
            CardTile(
              leading: const Icon(Icons.badge_outlined),
              title: l.identityTitle,
              subtitle: l.identityHint,
              onTap: () => _showIdentity(context, ref),
            ),
            CardTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: l.myAppointmentsTitle,
              onTap: () => _push(context, const MyAppointmentsScreen()),
            ),
            CardTile(
              leading: const Icon(Icons.folder_shared_outlined),
              title: l.recordsTitle,
              onTap: () => _push(context, const MedicalRecordsScreen()),
            ),
            CardTile(
              leading: const NavIcon(icon: Icons.notifications_none),
              title: l.notificationsTitle,
              trailing: _UnreadBadge(count: ref.watch(inboxProvider).asData?.value.unread ?? 0),
              onTap: () => _push(context, const NotificationsScreen()),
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
          FilledButton.icon(
            onPressed: () => _signOut(context, ref),
            style: FilledButton.styleFrom(backgroundColor: AfyaColors.dangerTint, foregroundColor: AfyaColors.danger),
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

/// Red count shown on the Notifications row; nothing when there is nothing unread.
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const Icon(Icons.chevron_right, color: AfyaColors.inkHint);
    // Sized by its text (no alignment/min width): a ListTile trailing widget must not fill the tile.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: AfyaColors.badge, borderRadius: BorderRadius.circular(12)),
      child: Text(
        '$count',
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
