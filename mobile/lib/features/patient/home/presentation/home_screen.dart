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
import '../../more/presentation/kit_more_screens.dart';
import '../../provider_discovery/presentation/find_screen.dart';

/// Home, content first: a slim greeting row with the bell, a search bar that opens Find care, six quick actions, the
/// next appointment and a slim support strip. There is no tall banner, so the first screen already shows real content.
/// The greeting has no name (names stay on the server).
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
                CircleIcon(icon, size: 48),
                const SizedBox(height: 6),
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
                  const CircleIcon(Icons.person_outline, size: 40),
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
              _SearchPill(label: l.actionFindProvider, onTap: () => _open(context, const FindScreen())),
              const SizedBox(height: AfyaSpacing.m),
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s, vertical: AfyaSpacing.s),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.4,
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
              const SizedBox(height: AfyaSpacing.m),
              _SupportStrip(
                title: l.homeSupportTitle,
                text: l.homeSupportText,
                onTap: () => _open(context, const EmergencyScreen()),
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

/// A search-style bar. It is a button, not a text field: tapping it opens Find care, where the real search lives.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: AfyaColors.hairline)),
        shadowColor: const Color(0x1A0450D6),
        elevation: 2,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.only(left: AfyaSpacing.m, right: 6, top: 6, bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: AfyaColors.inkHint),
                    const SizedBox(width: AfyaSpacing.s),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AfyaColors.inkHint),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: AfyaColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.tune, color: Colors.white, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A slim "24/7 health support" strip (opens the public emergency guidance, the one support content that exists).
class _SupportStrip extends StatelessWidget {
  const _SupportStrip({required this.title, required this.text, required this.onTap});

  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $text',
      child: ExcludeSemantics(
        child: SoftCard(
          color: AfyaColors.tint,
          padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m - 4, vertical: AfyaSpacing.s + 2),
          onTap: onTap,
          child: Row(
            children: [
              const CircleIcon(Icons.support_agent, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m - 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(text, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AfyaColors.inkHint),
            ],
          ),
        ),
      ),
    );
  }
}
