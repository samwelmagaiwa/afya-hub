import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../appointments/presentation/booking_screen.dart';

/// A provider found through search (design one, screen 5). The API gives a name, a profession, a role and the
/// facility, so that is all that is shown: there are no photos, ratings, reviews, experience or prices to display.
class ProviderProfileScreen extends StatelessWidget {
  const ProviderProfileScreen({super.key, required this.provider});

  final ProviderResult provider;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = provider;
    final theme = Theme.of(context);
    final open = p.facility.openNow;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          l.providerProfileTitle,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 250,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AfyaColors.primaryDeep, AfyaColors.primaryBright],
              ),
            ),
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.only(bottom: 44),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: InitialsAvatar(name: p.displayName, radius: 48),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Container(
              padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.l, AfyaSpacing.screen, AfyaSpacing.l),
              decoration: const BoxDecoration(
                color: AfyaColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(p.displayName, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 2),
                  Text(
                    p.profession.label(l),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                  ),
                  if (p.roleAtFacility != null)
                    Text(
                      p.roleAtFacility!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                    ),
                  const SizedBox(height: AfyaSpacing.m - 4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AfyaSpacing.s,
                    runSpacing: AfyaSpacing.s,
                    children: [
                      StatusChip(label: l.verifiedProfessional, tone: Tone.success),
                      if (open != null)
                        StatusChip(label: open ? l.openNow : l.closedNow, tone: open ? Tone.success : Tone.neutral),
                    ],
                  ),
                  const SizedBox(height: AfyaSpacing.l),
                  StatRow(
                    items: [
                      (Fmt.distance(context, p.facility.distanceKm), l.labelDistance),
                      (p.profession.label(l), l.filterProfession),
                    ],
                  ),
                  SectionHeader(l.providerWorksAt),
                  SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LabeledValue(label: l.labelFacility, value: p.facility.name),
                        LabeledValue(label: l.labelAddress, value: p.facility.addressText),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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
