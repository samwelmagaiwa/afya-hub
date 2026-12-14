import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import 'appointment_details_screen.dart';

/// Shown after a booking (design 16). The honest state is "sent to the provider": the booking is confirmed only
/// when the provider accepts it, and it lapses after 12 hours without an answer.
class BookedScreen extends StatelessWidget {
  const BookedScreen({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = appointment;
    final theme = Theme.of(context);
    final colors = toneColors(context, Tone.success);
    return Scaffold(
      appBar: AppBar(title: Text(l.bookedTitle), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          const SizedBox(height: AfyaSpacing.l),
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: colors.background,
              child: Icon(Icons.check, size: 44, color: colors.foreground),
            ),
          ),
          const SizedBox(height: AfyaSpacing.m),
          Text(l.bookedHeadline, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: AfyaSpacing.s),
          Text(l.bookedExplain, textAlign: TextAlign.center),
          const SizedBox(height: AfyaSpacing.l),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AfyaSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(a.providerName, style: theme.textTheme.titleMedium)),
                      StatusChip(label: a.status.label(l), tone: a.status.tone),
                    ],
                  ),
                  LabeledValue(label: l.labelWhen, value: Fmt.dayAndTime(context, a.startsAt)),
                  LabeledValue(label: l.labelService, value: '${a.family.label(l)} · ${a.mode.label(l)}'),
                  LabeledValue(label: l.labelFacility, value: a.facilityName),
                ],
              ),
            ),
          ),
          const SizedBox(height: AfyaSpacing.l),
          FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => AppointmentDetailsScreen(appointmentId: a.id)),
            ),
            child: Text(l.viewAppointment),
          ),
          const SizedBox(height: AfyaSpacing.s),
          OutlinedButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: Text(l.backToHome),
          ),
        ],
      ),
    );
  }
}
