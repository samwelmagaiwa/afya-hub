import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../common/profile/presentation/patient_name_provider.dart';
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
          SectionHeader(l.providerWorksAt),
          SoftCard(
            child: Column(
              children: [
                DetailRow(icon: Icons.local_hospital_outlined, label: l.labelFacility, value: p.facility.name),
                DetailRow(icon: Icons.place_outlined, label: l.labelAddress, value: p.facility.addressText),
              ],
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
