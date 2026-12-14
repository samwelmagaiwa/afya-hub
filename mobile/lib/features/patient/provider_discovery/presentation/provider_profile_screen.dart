import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../appointments/presentation/booking_screen.dart';

/// A provider found through search (design 12). The API gives a name, a profession, a role and the facility, so
/// that is all that is shown: there are no photos, ratings, reviews, experience or prices to display.
class ProviderProfileScreen extends StatelessWidget {
  const ProviderProfileScreen({super.key, required this.provider});

  final ProviderResult provider;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = provider;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.providerProfileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          Center(child: InitialsAvatar(name: p.displayName, radius: 44)),
          const SizedBox(height: AfyaSpacing.m),
          Text(p.displayName, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
          Text(p.profession.label(l), textAlign: TextAlign.center),
          if (p.roleAtFacility != null) Text(p.roleAtFacility!, textAlign: TextAlign.center),
          const SizedBox(height: AfyaSpacing.s),
          Center(child: StatusChip(label: l.verifiedProfessional, tone: Tone.success)),
          SectionHeader(l.providerWorksAt),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AfyaSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledValue(label: l.labelFacility, value: p.facility.name),
                  LabeledValue(label: l.labelAddress, value: p.facility.addressText),
                  LabeledValue(label: l.labelDistance, value: Fmt.distance(context, p.facility.distanceKm)),
                  if (p.facility.openNow != null)
                    StatusChip(
                      label: p.facility.openNow! ? l.openNow : l.closedNow,
                      tone: p.facility.openNow! ? Tone.success : Tone.neutral,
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
