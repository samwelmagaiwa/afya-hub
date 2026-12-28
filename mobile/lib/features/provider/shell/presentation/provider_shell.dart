import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../common/notifications/presentation/notifications_screen.dart';
import '../../../common/profile/presentation/profile_screen.dart';
import '../../../patient/appointments/presentation/my_appointments_screen.dart';
import '../../../patient/consultations/presentation/visit_history_screen.dart';
import '../../../patient/more/presentation/kit_more_screens.dart';
import '../../../patient/nursing_services/presentation/nursing_catalogue_screen.dart';
import '../../../patient/shell/presentation/patient_shell.dart';
import '../../availability/presentation/availability_screen.dart';
import '../../earnings/presentation/earnings_screen.dart';
import '../../follow_up/presentation/assigned_follow_ups_screen.dart';
import '../../pharmacy/presentation/pharmacy_counter_screen.dart';
import '../../diagnostics/presentation/critical_results_screen.dart';
import '../../diagnostics/presentation/imaging_queue_screen.dart';
import '../../diagnostics/presentation/lab_queue_screen.dart';
import '../../pharmacy/presentation/pharmacy_orders_screen.dart';
import '../../../../shared/models/api_enums.dart';

/// The provider area, for a professional whose registration is verified and current: assigned appointments,
/// consultations, procedures and the account menu. What each button does is checked again by the server.
class ProviderShell extends ConsumerStatefulWidget {
  const ProviderShell({super.key, required this.context});

  final AccountContext context;

  @override
  ConsumerState<ProviderShell> createState() => _ProviderShellState();
}

class _ProviderShellState extends ConsumerState<ProviderShell> {
  int _index = 0;
  final _visited = <int>{0};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final account = widget.context;
    final unread = ref.watch(inboxProvider).asData?.value.unread ?? 0;
    Widget tab(int i) {
      if (!_visited.contains(i)) return const SizedBox.shrink();
      return switch (i) {
        0 => const MyAppointmentsScreen(asProvider: true),
        1 => const VisitHistoryScreen(asProvider: true),
        2 => _ToolsScreen(profession: account.professional?.profession),
        3 => const NotificationsScreen(asProvider: true),
        _ => ProfileScreen(
            account: account,
            asProvider: true,
            onSwitchArea: account.patient != null
                ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PatientShell(context: account)))
                : null,
            switchLabel: l.switchToPatientArea,
          ),
      };
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: [for (var i = 0; i < 5; i++) tab(i)]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AfyaColors.hairline)),
          boxShadow: [BoxShadow(color: Color(0x0F0450D6), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() {
            _index = i;
            _visited.add(i);
          }),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.event_note_outlined),
              selectedIcon: const Icon(Icons.event_note),
              label: l.tabAppointments,
            ),
            NavigationDestination(
              icon: const Icon(Icons.medical_services_outlined),
              selectedIcon: const Icon(Icons.medical_services),
              label: l.tabConsultations,
            ),
            NavigationDestination(
              icon: const Icon(Icons.healing_outlined),
              selectedIcon: const Icon(Icons.healing),
              label: l.tabProcedures,
            ),
            NavigationDestination(
              icon: NavIcon(icon: Icons.notifications_none, count: unread),
              selectedIcon: NavIcon(icon: Icons.notifications, count: unread),
              label: l.tabNotifications,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l.tabProfile,
            ),
          ],
        ),
      ),
    );
  }
}

/// The nursing catalogue and the prescription form (layout only) for the professional.
class _ToolsScreen extends StatelessWidget {
  const _ToolsScreen({required this.profession});

  /// Only which tile is drawn; the server decides who may dispense.
  final Profession? profession;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pharmacist = profession == Profession.pharmacist;
    return Scaffold(
      appBar: AppBar(title: Text(l.tabProcedures)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          CardTile(
            leading: const CircleIcon(Icons.event_available_outlined, size: 44),
            title: l.availTitle,
            subtitle: l.availHint,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AvailabilityScreen())),
          ),
          CardTile(
            leading: const CircleIcon(Icons.account_balance_wallet_outlined, size: 44),
            title: l.poTitle,
            subtitle: l.poHint,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EarningsScreen())),
          ),
          if (profession == Profession.laboratoryPractitioner || profession == Profession.laboratoryTechnician)
            CardTile(
              leading: const CircleIcon(Icons.science_outlined, size: 44),
              title: l.dxLabWork,
              subtitle: l.dxLabWorkHint,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LabQueueScreen(canAuthorise: profession == Profession.laboratoryPractitioner),
                ),
              ),
            ),
          if (profession == Profession.medicalPractitioner || profession == Profession.dentist)
            CardTile(
              leading: const CircleIcon(Icons.priority_high, size: 44),
              title: l.dxCriticalTitle,
              subtitle: l.dxCriticalHint,
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CriticalResultsScreen())),
            ),
          if (profession == Profession.radiographer || profession == Profession.medicalPractitioner)
            CardTile(
              leading: const CircleIcon(Icons.image_search_outlined, size: 44),
              title: l.dxImagingWork,
              subtitle: l.dxImagingWorkHint,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ImagingQueueScreen(reporter: profession == Profession.medicalPractitioner),
                ),
              ),
            ),
          if (pharmacist)
            CardTile(
              leading: const CircleIcon(Icons.shopping_bag_outlined, size: 44),
              title: l.odQueueTitle,
              subtitle: l.odQueueHint,
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PharmacyOrdersScreen())),
            ),
          if (pharmacist)
            CardTile(
              leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44),
              title: l.phCounterTitle,
              subtitle: l.phCounterHint,
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PharmacyCounterScreen())),
            )
          else
            CardTile(
              leading: const CircleIcon(Icons.event_repeat, size: 44),
              title: l.fuAssignedTitle,
              subtitle: l.fuAssignedHint,
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AssignedFollowUpsScreen())),
            ),
          CardTile(
            leading: const CircleIcon(Icons.healing_outlined, size: 44),
            title: l.nursingTitle,
            subtitle: l.nursingProviderHint,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NursingCatalogueScreen())),
          ),
          CardTile(
            leading: const CircleIcon(Icons.receipt_long_outlined, size: 44),
            title: l.previewCreatePrescriptionTitle,
            trailing: StatusChip(label: l.soon),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CreatePrescriptionPreview())),
          ),
        ],
      ),
    );
  }
}
