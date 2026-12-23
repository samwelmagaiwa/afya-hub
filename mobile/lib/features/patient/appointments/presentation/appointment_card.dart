import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';

/// One appointment in a list (design one, screen 8): date and time with the status chip, then who and what, and
/// optionally the two tinted actions (Reschedule, Cancel) of the design.
class AppointmentCard extends StatelessWidget {
  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
    this.forProvider = false,
    this.onReschedule,
    this.onCancel,
  });

  final Appointment appointment;
  final VoidCallback onTap;

  /// The professional's list shows the patient's public reference instead of the professional's name.
  final bool forProvider;

  /// Shown as tinted buttons under the card when given.
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = appointment;
    final theme = Theme.of(context);
    final title = forProvider ? l.patientReference(a.subject.publicId) : a.providerName;
    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(Fmt.dayAndTime(context, a.startsAt), style: theme.textTheme.titleSmall)),
              const SizedBox(width: AfyaSpacing.s),
              StatusChip(label: a.status.label(l), tone: a.status.tone),
            ],
          ),
          const SizedBox(height: AfyaSpacing.m - 4),
          Row(
            children: [
              // A patient is shown by Patient ID, so a provider sees a person icon, not letters taken from the ID.
              forProvider ? const CircleIcon(Icons.person_outline, size: 44) : InitialsAvatar(name: a.providerName, radius: 22),
              const SizedBox(width: AfyaSpacing.m - 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    Text(
                      '${a.family.label(l)} · ${a.mode.label(l)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                    ),
                    Text(
                      a.facilityName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onReschedule != null || onCancel != null) ...[
            const SizedBox(height: AfyaSpacing.m - 4),
            Row(
              children: [
                if (onReschedule != null)
                  Expanded(
                    child: _TintButton(
                      label: l.reschedule,
                      onPressed: onReschedule!,
                      background: AfyaColors.tintStrong,
                      foreground: AfyaColors.primary,
                    ),
                  ),
                if (onReschedule != null && onCancel != null) const SizedBox(width: AfyaSpacing.m - 4),
                if (onCancel != null)
                  Expanded(
                    child: _TintButton(
                      label: l.cancelShort,
                      onPressed: onCancel!,
                      background: AfyaColors.dangerTint,
                      foreground: AfyaColors.danger,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TintButton extends StatelessWidget {
  const _TintButton({required this.label, required this.onPressed, required this.background, required this.foreground});

  final String label;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      child: Text(label),
    );
  }
}
