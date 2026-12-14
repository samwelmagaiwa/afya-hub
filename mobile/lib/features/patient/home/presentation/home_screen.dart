import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../common/emergency/presentation/emergency_screen.dart';
import '../../../common/notifications/presentation/notifications_screen.dart';
import '../../appointments/presentation/appointment_card.dart';
import '../../appointments/presentation/appointment_details_screen.dart';
import '../../appointments/presentation/appointment_providers.dart';
import '../../more/presentation/more_screen.dart';
import '../../nursing_services/presentation/nursing_catalogue_screen.dart';

/// Home (designs 3 and 7): a greeting without a name (names stay on the server), quick actions and the next
/// appointment. [onGoTo] switches the shell's tab (1 = appointments, 2 = find).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.account, required this.onGoTo});

  final AccountContext account;
  final ValueChanged<int> onGoTo;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appointments = ref.watch(myAppointmentsProvider);
    final inbox = ref.watch(inboxProvider);
    final unread = inbox.asData?.value.unread ?? 0;
    Widget action(IconData icon, String label, VoidCallback onTap) => InkWell(
          borderRadius: BorderRadius.circular(AfyaSpacing.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AfyaSpacing.s),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 26, backgroundColor: theme.colorScheme.primaryContainer, child: Icon(icon, color: theme.colorScheme.onPrimaryContainer)),
                const SizedBox(height: 6),
                Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(l.homeGreeting),
        actions: [
          IconButton(
            tooltip: l.notificationsTitle,
            onPressed: () => _open(context, const NotificationsScreen()),
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(inboxProvider);
          ref.invalidate(myAppointmentsProvider);
          await ref.read(myAppointmentsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            Text(l.homeQuestion, style: theme.textTheme.headlineSmall),
            const SizedBox(height: AfyaSpacing.m),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 0.82,
              children: [
                action(Icons.search, l.actionFindProvider, () => onGoTo(2)),
                action(Icons.event_note_outlined, l.actionAppointments, () => onGoTo(1)),
                action(Icons.healing_outlined, l.actionNursing, () => _open(context, const NursingCatalogueScreen())),
                action(Icons.emergency_outlined, l.actionEmergency, () => _open(context, const EmergencyScreen())),
                action(Icons.history, l.actionVisits, () => _open(context, const MoreScreen())),
                action(Icons.apps, l.moreTitle, () => _open(context, const MoreScreen())),
              ],
            ),
            SectionHeader(l.homeNextAppointment, trailing: TextButton(onPressed: () => onGoTo(1), child: Text(l.viewAll))),
            appointments.when(
              skipLoadingOnRefresh: true,
              loading: () => const Padding(padding: EdgeInsets.all(AfyaSpacing.l), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(l.homeLoadFailed),
                  trailing: TextButton(onPressed: () => ref.invalidate(myAppointmentsProvider), child: Text(l.retry)),
                ),
              ),
              data: (all) {
                final now = DateTime.now().toUtc();
                final upcoming = all.where((a) => a.status.isOpen && a.endsAt.isAfter(now)).toList()
                  ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
                if (upcoming.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AfyaSpacing.m),
                      child: Column(
                        children: [
                          Text(l.homeNoAppointment),
                          const SizedBox(height: AfyaSpacing.s),
                          OutlinedButton(onPressed: () => onGoTo(2), child: Text(l.actionFindProvider)),
                        ],
                      ),
                    ),
                  );
                }
                return AppointmentCard(
                  appointment: upcoming.first,
                  onTap: () => _open(context, AppointmentDetailsScreen(appointmentId: upcoming.first.id)),
                );
              },
            ),
            if (account.patient != null) ...[
              const SizedBox(height: AfyaSpacing.m),
              Text('${l.patientIdLabel}: ${account.patient!.patientId}', style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
