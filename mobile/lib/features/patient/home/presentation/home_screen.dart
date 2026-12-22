import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../common/emergency/presentation/emergency_screen.dart';
import '../../../common/notifications/presentation/notifications_screen.dart';
import '../../../common/profile/presentation/patient_name_provider.dart';
import '../../appointments/presentation/appointment_card.dart';
import '../../appointments/presentation/appointment_details_screen.dart';
import '../../appointments/presentation/appointment_providers.dart';
import '../../consultations/presentation/medical_records_screen.dart';
import '../../more/presentation/more_screen.dart';
import '../../nursing_services/presentation/nursing_catalogue_screen.dart';
import '../../more/presentation/preview_screens.dart';
import '../../more/presentation/kit_more_screens.dart';
import '../../provider_discovery/presentation/find_screen.dart';

/// Home as in the design: a greeting row (initials, name, emergency cross, bell), the blue "Your health journey starts
/// here" banner, six quick-action tiles, featured services, the next appointment and a 24/7 support card.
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

    final name = ref.watch(patientNameProvider).asData?.value;

    Widget tile(IconData icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: afyaCardShadow),
        child: Material(
          color: AfyaColors.field,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AfyaColors.hairline),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            onTap: onTap,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AfyaSpacing.m, horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleIcon(icon, size: 44, background: Colors.white),
                    const SizedBox(height: AfyaSpacing.s),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: AfyaColors.ink, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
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
            ref.invalidate(patientNameProvider);
            await ref.read(myAppointmentsProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.m, AfyaSpacing.screen, AfyaSpacing.l),
            children: [
              Row(
                children: [
                  name == null
                      ? const CircleIcon(Icons.person_outline, size: 48)
                      : Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(color: AfyaColors.tint, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Text(
                            initialsOf(name),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AfyaColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                  const SizedBox(width: AfyaSpacing.m - 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l.homeGreeting},',
                          style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                        ),
                        Text(
                          name ?? l.homeWelcomeBack,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.emergencyTitle,
                    onPressed: () => _open(context, const EmergencyScreen()),
                    icon: const Icon(Icons.add, color: AfyaColors.danger, size: 30),
                  ),
                  IconButton(
                    tooltip: l.notificationsTitle,
                    onPressed: () => onGoTo(2),
                    icon: NavIcon(icon: Icons.notifications_none, count: unread),
                  ),
                ],
              ),
              const SizedBox(height: AfyaSpacing.m),
              _Banner(
                title: l.homeHeroTitle,
                action: l.homeHeroAction,
                onTap: () => _open(context, const FindScreen()),
              ),
              const SizedBox(height: AfyaSpacing.m),
              GridView.count(
                clipBehavior: Clip.none,
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AfyaSpacing.s + 2,
                crossAxisSpacing: AfyaSpacing.s + 2,
                childAspectRatio: 1.02,
                children: [
                  tile(Icons.health_and_safety_outlined, l.actionBook, () => _open(context, const FindScreen())),
                  tile(Icons.calendar_month_outlined, l.actionAppointments, () => onGoTo(1)),
                  tile(Icons.biotech_outlined, l.actionLabResults, () => _open(context, const LabResultsPreview())),
                  tile(
                    Icons.folder_shared_outlined,
                    l.actionRecords,
                    () => _open(context, const MedicalRecordsScreen()),
                  ),
                  tile(Icons.headset_mic_outlined, l.actionVirtual, () => _open(context, const TelehealthPreview())),
                  tile(Icons.more_horiz, l.moreTitle, () => _open(context, const MoreScreen())),
                ],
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
              SectionHeader(
                l.homeFeatured,
                trailing: TextButton(
                  onPressed: () => _open(context, const MoreScreen()),
                  child: Text('${l.viewAll} →'),
                ),
              ),
              _FeatureRow(
                icon: Icons.videocam_outlined,
                title: l.homeFeaturedVirtual,
                text: l.homeFeaturedVirtualText,
                onTap: () => _open(context, const TelehealthPreview()),
              ),
              const SizedBox(height: AfyaSpacing.s + 2),
              _FeatureRow(
                icon: Icons.healing_outlined,
                title: l.nursingTitle,
                text: l.nursingHint,
                onTap: () => _open(context, const NursingCatalogueScreen()),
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

/// The blue "Your health journey starts here" banner: title, the booking action and a translucent icon tile.
class _Banner extends StatelessWidget {
  const _Banner({required this.title, required this.action, required this.onTap});

  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $action',
      child: ExcludeSemantics(
        child: BannerShadow(
          radius: 24,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.all(AfyaSpacing.l - 4),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [AfyaColors.primaryDeep, AfyaColors.primaryBright],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: AfyaSpacing.s + 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    action,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AfyaSpacing.m),
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.medical_services_outlined, color: Colors.white, size: 38),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One featured service: an icon tile, a bold title and a line of text, on a tinted card.
class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.text, required this.onTap});

  final IconData icon;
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
          color: AfyaColors.field,
          padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.m - 2),
          onTap: onTap,
          child: Row(
            children: [
              CircleIcon(icon, size: 48, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(text, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "24/7 health support" card (opens the public emergency guidance, the one support content that exists).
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
          color: AfyaColors.field,
          padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.m),
          onTap: onTap,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(text, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                  ],
                ),
              ),
              const SizedBox(width: AfyaSpacing.m),
              const CircleIcon(Icons.headset_mic_outlined, size: 48, background: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
