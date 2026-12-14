import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../common/emergency/presentation/emergency_screen.dart';
import '../../../common/notifications/presentation/notifications_screen.dart';
import '../../appointments/presentation/appointment_card.dart';
import '../../appointments/presentation/appointment_details_screen.dart';
import '../../appointments/presentation/appointment_providers.dart';
import '../../consultations/presentation/medical_records_screen.dart';
import '../../more/presentation/more_screen.dart';
import '../../more/presentation/preview_screens.dart';
import '../../provider_discovery/presentation/find_screen.dart';

/// Home as in the design: greeting row with the bell, the blue "Book an appointment" banner, six quick actions,
/// Featured services. The greeting has no name (names stay on the server). The next appointment sits below.
/// [onGoTo] switches the shell's tab (1 = appointments, 2 = notifications).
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
    final unread = ref.watch(inboxProvider).asData?.value.unread ?? 0;

    Widget action(IconData icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AfyaSpacing.s),
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIcon(icon, size: 56),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(inboxProvider);
            ref.invalidate(myAppointmentsProvider);
            await ref.read(myAppointmentsProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.m, AfyaSpacing.screen, AfyaSpacing.l),
            children: [
              Row(
                children: [
                  const CircleIcon(Icons.person_outline, size: 48),
                  const SizedBox(width: AfyaSpacing.m - 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.homeGreeting, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                        Text(
                          l.homeWelcomeBack,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(side: BorderSide(color: AfyaColors.hairline)),
                    child: IconButton(
                      tooltip: l.notificationsTitle,
                      onPressed: () => onGoTo(2),
                      icon: NavIcon(icon: Icons.notifications_none, count: unread),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AfyaSpacing.m),
              HeroBanner(
                title: l.homeHeroTitle,
                action: l.homeHeroAction,
                onTap: () => _open(context, const FindScreen()),
              ),
              const SizedBox(height: AfyaSpacing.m),
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s, vertical: AfyaSpacing.s),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.0,
                  children: [
                    action(Icons.health_and_safety_outlined, l.actionBook, () => _open(context, const FindScreen())),
                    action(Icons.calendar_month_outlined, l.actionAppointments, () => onGoTo(1)),
                    action(Icons.biotech_outlined, l.actionLabResults, () => _open(context, const LabResultsPreview())),
                    action(
                      Icons.folder_shared_outlined,
                      l.actionRecords,
                      () => _open(context, const MedicalRecordsScreen()),
                    ),
                    action(
                      Icons.headset_mic_outlined,
                      l.actionVirtual,
                      () => _open(context, const TelehealthPreview()),
                    ),
                    action(Icons.more_horiz, l.moreTitle, () => _open(context, const MoreScreen())),
                  ],
                ),
              ),
              SectionHeader(
                l.homeFeatured,
                trailing: TextButton(
                  onPressed: () => _open(context, const MoreScreen()),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Text(l.viewAll), const SizedBox(width: 4), const Icon(Icons.arrow_forward, size: 14)],
                  ),
                ),
              ),
              _SupportBanner(
                title: l.homeSupportTitle,
                text: l.homeSupportText,
                onTap: () => _open(context, const EmergencyScreen()),
              ),
              SectionHeader(
                l.homeNextAppointment,
                trailing: TextButton(onPressed: () => onGoTo(1), child: Text(l.viewAll)),
              ),
              appointments.when(
                skipLoadingOnRefresh: true,
                loading: () => const Padding(
                  padding: EdgeInsets.all(AfyaSpacing.l),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => SoftCard(
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off_outlined, color: AfyaColors.inkSoft),
                      const SizedBox(width: AfyaSpacing.m),
                      Expanded(child: Text(l.homeLoadFailed)),
                      TextButton(onPressed: () => ref.invalidate(myAppointmentsProvider), child: Text(l.retry)),
                    ],
                  ),
                ),
                data: (all) {
                  final now = DateTime.now().toUtc();
                  final upcoming = all.where((a) => a.status.isOpen && a.endsAt.isAfter(now)).toList()
                    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
                  if (upcoming.isEmpty) {
                    return SoftCard(
                      child: Column(
                        children: [
                          Text(l.homeNoAppointment, textAlign: TextAlign.center),
                          const SizedBox(height: AfyaSpacing.s),
                          OutlinedButton(
                            onPressed: () => _open(context, const FindScreen()),
                            child: Text(l.actionFindProvider),
                          ),
                        ],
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
                Text(
                  '${l.patientIdLabel}: ${account.patient!.patientId}',
                  style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "24/7 Health Support" banner (opens the public emergency guidance, the one support content that exists).
class _SupportBanner extends StatelessWidget {
  const _SupportBanner({required this.title, required this.text, required this.onTap});

  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $text',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: AfyaColors.tintStrong,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 92,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(AfyaSpacing.m),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(text, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(right: AfyaSpacing.m),
                    child: CircleIcon(Icons.support_agent, size: 64, background: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
