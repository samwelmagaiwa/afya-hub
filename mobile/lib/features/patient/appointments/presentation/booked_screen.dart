import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import 'appointment_details_screen.dart';

/// Shown after a booking (design one, screen 7). The honest state is "sent to the provider": the booking is
/// confirmed only when the provider accepts it, and it lapses after 12 hours without an answer.
class BookedScreen extends StatelessWidget {
  const BookedScreen({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = appointment;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.bookedTitle),
        // After a booking there is nothing to go back to in the flow, so the arrow returns to the app's home.
        leading: BackButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          // Good news in one compact row: a green tick beside the words, so the details are on the first screen.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AfyaColors.success,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x4006AF64), blurRadius: 16, offset: Offset(0, 6))],
                  ),
                  child: const Icon(Icons.check, size: 30, color: Colors.white),
                ),
              ),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.bookedHeadline, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: AfyaSpacing.xs),
                    Text(l.bookedExplain, style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AfyaSpacing.m),
          Container(
            padding: const EdgeInsets.all(AfyaSpacing.m),
            decoration: BoxDecoration(color: AfyaColors.tint, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleIcon(Icons.calendar_month_outlined, size: 44, background: Colors.white),
                    const SizedBox(width: AfyaSpacing.m - 4),
                    Expanded(child: Text(Fmt.dayAndTime(context, a.startsAt), style: theme.textTheme.titleMedium)),
                  ],
                ),
                const Divider(height: AfyaSpacing.l),
                Row(
                  children: [
                    InitialsAvatar(name: a.providerName, radius: 22),
                    const SizedBox(width: AfyaSpacing.m - 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.providerName, style: theme.textTheme.titleSmall),
                          Text(
                            '${a.family.label(l)} · ${a.mode.label(l)}',
                            style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                          ),
                          Text(a.facilityName, style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AfyaSpacing.s),
                StatusChip(label: a.status.label(l), tone: a.status.tone),
              ],
            ),
          ),
          const SizedBox(height: AfyaSpacing.l),
          FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).pushReplacement(MaterialPageRoute<void>(builder: (_) => AppointmentDetailsScreen(appointmentId: a.id))),
            child: Text(l.viewAppointment),
          ),
          const SizedBox(height: AfyaSpacing.s),
          TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: Text(l.backToHome, style: const TextStyle(decoration: TextDecoration.underline)),
          ),
        ],
      ),
    );
  }
}
