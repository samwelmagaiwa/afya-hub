import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/east_africa_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/profile/presentation/patient_name_provider.dart';
import '../../appointments/presentation/booking_screen.dart';

/// A provider found through search (design one, screen 5). The API gives a name, a profession, a role and the
/// facility, so that is all that is shown: there are no photos, ratings, reviews, experience or prices to display.
class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({super.key, required this.provider});

  final ProviderResult provider;

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = widget.provider;
    final open = p.facility.openNow;
    return Scaffold(
      appBar: AppBar(title: Text(l.providerProfileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          PersonBanner(
            initials: initialsOf(p.displayName),
            title: p.displayName,
            lines: [p.profession.label(l), if (p.roleAtFacility != null) p.roleAtFacility!],
            footer: Wrap(
              spacing: AfyaSpacing.s,
              runSpacing: AfyaSpacing.xs,
              children: [
                StatusChip(label: l.verifiedProfessional, tone: Tone.success),
                if (open != null)
                  StatusChip(label: open ? l.openNow : l.closedNow, tone: open ? Tone.success : Tone.neutral),
              ],
            ),
          ),
          const SizedBox(height: AfyaSpacing.m),
          StatRow(
            items: [
              (Fmt.distance(context, p.facility.distanceKm), l.labelDistance),
              (p.profession.label(l), l.filterProfession),
            ],
          ),
          const SizedBox(height: AfyaSpacing.m),
          PillTabs(
            labels: [l.profileTabAbout, l.profileTabAvailability],
            selected: _tab,
            onSelected: (i) => setState(() => _tab = i),
          ),
          if (_tab == 0) ...[
            SectionHeader(l.providerWorksAt),
            SoftCard(
              child: Column(
                children: [
                  DetailRow(icon: Icons.local_hospital_outlined, label: l.labelFacility, value: p.facility.name),
                  DetailRow(icon: Icons.place_outlined, label: l.labelAddress, value: p.facility.addressText),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: AfyaSpacing.m),
            Text(
              l.providerOpenDaysHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
            ),
            const SizedBox(height: AfyaSpacing.s),
            _OpenDays(providerId: p.providerId),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          child: FilledButton(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BookingScreen(provider: p))),
            child: Text(l.bookAppointment),
          ),
        ),
      ),
    );
  }
}

/// The days with open times in the next two weeks, read-only: booking is where a time is chosen. The times come from
/// the same slots endpoint the booking screen uses, so nothing here is invented.
class _OpenDays extends ConsumerStatefulWidget {
  const _OpenDays({required this.providerId});

  final String providerId;

  @override
  ConsumerState<_OpenDays> createState() => _OpenDaysState();
}

class _OpenDaysState extends ConsumerState<_OpenDays> {
  late Future<List<OpenSlot>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<OpenSlot>> _load() {
    final now = DateTime.now().toUtc();
    return ref
        .read(discoveryRepositoryProvider)
        .slots(widget.providerId, from: now, to: now.add(const Duration(days: 14)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<List<OpenSlot>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(padding: EdgeInsets.all(AfyaSpacing.l), child: LoadingView());
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: () => setState(() => _future = _load()));
        }
        final slots = snapshot.data!;
        if (slots.isEmpty) {
          return EmptyView(icon: Icons.event_busy_outlined, title: l.noSlotsTitle, message: l.noSlotsBody);
        }
        final byDay = <DateTime, List<OpenSlot>>{};
        for (final s in slots) {
          byDay.putIfAbsent(startOfEatDay(s.startsAt), () => []).add(s);
        }
        final days = byDay.keys.toList()..sort();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final d in days)
              Padding(
                padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
                child: SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Fmt.day(context, d),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AfyaSpacing.s),
                      Wrap(
                        spacing: AfyaSpacing.s,
                        runSpacing: AfyaSpacing.xs,
                        children: [
                          for (final s in byDay[d]!)
                            Chip(
                              label: Text(Fmt.time(context, s.startsAt)),
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: AfyaColors.hairline),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
