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
      appBar: AppBar(title: Text(l.bookedTitle), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          const SizedBox(height: AfyaSpacing.l),
          const Center(child: _SuccessMark()),
          const SizedBox(height: AfyaSpacing.l),
          Text(l.bookedHeadline, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: AfyaSpacing.s),
          Text(
            l.bookedExplain,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
          ),
          const SizedBox(height: AfyaSpacing.l),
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
                    StatusChip(label: a.status.label(l), tone: a.status.tone),
                  ],
                ),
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

/// The green tick with a few confetti dots around it.
class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    const dots = <(double, double, double, Color)>[
      (8, 20, 7, AfyaColors.primary),
      (30, 2, 6, Color(0xFFB04CE0)),
      (122, 6, 6, AfyaColors.star),
      (136, 52, 7, Color(0xFF29B6F6)),
      (4, 84, 6, Color(0xFFE5484D)),
      (118, 120, 6, AfyaColors.primary),
      (22, 128, 7, AfyaColors.star),
    ];
    return ExcludeSemantics(
      child: SizedBox(
        width: 150,
        height: 150,
        child: Stack(
          children: [
            for (final d in dots)
              Positioned(
                left: d.$1,
                top: d.$2,
                child: Container(
                  width: d.$3,
                  height: d.$3,
                  decoration: BoxDecoration(color: d.$4, shape: BoxShape.circle),
                ),
              ),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AfyaColors.success,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x4006AF64), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: const Icon(Icons.check, size: 58, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
