import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';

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
          GradientHeaderCard(
            leading: const CircleIcon(Icons.local_hospital_outlined, size: 44, background: Colors.white),
            title: f.name,
            subtitle: f.type.label(l),
            trailing: f.openNow == null
                ? null
                : StatusChip(
                    label: f.openNow! ? l.openNow : l.closedNow,
                    tone: f.openNow! ? Tone.success : Tone.neutral,
                  ),
          ),
          const SizedBox(height: AfyaSpacing.m),
          SoftCard(
            child: Column(
              children: [
                DetailRow(icon: Icons.place_outlined, label: l.labelAddress, value: f.addressText),
                DetailRow(icon: Icons.near_me_outlined, label: l.labelDistance, value: Fmt.distance(context, f.distanceKm)),
              ],
            ),
          ),
          SectionHeader(l.facilityServices),
          if (f.services.isEmpty)
            Text(l.facilityNoServices)
          else
            for (final s in f.services)
              Padding(
                padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
                child: SoftCard(
                  child: Row(
                    children: [
                      const CircleIcon(Icons.medical_services_outlined, size: 44),
                      const SizedBox(width: AfyaSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.family.label(l), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              s.modes.map((m) => m.label(l)).join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: AfyaSpacing.s),
          Text(l.facilityClaimsNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
