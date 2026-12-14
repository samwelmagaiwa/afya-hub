import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';

/// One appointment in a list (designs 17 and 22): who, when, where, and the status as a chip.
class AppointmentCard extends StatelessWidget {
  const AppointmentCard({super.key, required this.appointment, required this.onTap, this.forProvider = false});

  final Appointment appointment;
  final VoidCallback onTap;

  /// The professional's list shows the patient's public reference instead of the professional's name.
  final bool forProvider;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = appointment;
    final theme = Theme.of(context);
    final title = forProvider ? l.patientReference(a.subject.publicId) : a.providerName;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AfyaSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InitialsAvatar(name: forProvider ? a.subject.publicId : a.providerName),
                  const SizedBox(width: AfyaSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        Text('${a.family.label(l)} · ${a.mode.label(l)}', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  StatusChip(label: a.status.label(l), tone: a.status.tone),
                ],
              ),
              const SizedBox(height: AfyaSpacing.s),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(Fmt.dayAndTime(context, a.startsAt))),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(a.facilityName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
