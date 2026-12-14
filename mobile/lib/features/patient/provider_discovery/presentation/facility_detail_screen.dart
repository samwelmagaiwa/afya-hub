import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';

/// A facility from the search (design 13). It shows what the facility claims to offer and where it is. Booking
/// goes through a provider, so there is no booking button here; opening hours and prices are not in the API.
class FacilityDetailScreen extends StatelessWidget {
  const FacilityDetailScreen({super.key, required this.facility});

  final FacilityResult facility;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = facility;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.facilityDetailTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          Row(
            children: [
              const CircleAvatar(radius: 32, child: Icon(Icons.local_hospital_outlined, size: 30)),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.name, style: theme.textTheme.titleLarge),
                    Text(f.type.label(l)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AfyaSpacing.m),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AfyaSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledValue(label: l.labelAddress, value: f.addressText),
                  LabeledValue(label: l.labelDistance, value: Fmt.distance(context, f.distanceKm)),
                  if (f.openNow != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: StatusChip(
                        label: f.openNow! ? l.openNow : l.closedNow,
                        tone: f.openNow! ? Tone.success : Tone.neutral,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SectionHeader(l.facilityServices),
          if (f.services.isEmpty)
            Text(l.facilityNoServices)
          else
            for (final s in f.services)
              Card(
                child: ListTile(
                  title: Text(s.family.label(l)),
                  subtitle: Text(s.modes.map((m) => m.label(l)).join(' · ')),
                ),
              ),
          const SizedBox(height: AfyaSpacing.s),
          Text(l.facilityClaimsNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
