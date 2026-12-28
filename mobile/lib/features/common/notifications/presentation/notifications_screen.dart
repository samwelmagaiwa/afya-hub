import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/appointments/presentation/appointment_details_screen.dart';
import '../../../patient/diagnostics/presentation/my_imaging_screen.dart';
import '../../../patient/diagnostics/presentation/my_lab_screen.dart';
import '../../../provider/diagnostics/presentation/critical_results_screen.dart';
import '../../../provider/diagnostics/presentation/imaging_queue_screen.dart';
import '../../../provider/diagnostics/presentation/lab_queue_screen.dart';

final inboxProvider = FutureProvider.autoDispose<Inbox>((ref) {
  return ref.watch(notificationRepositoryProvider).inbox();
});

/// The in-app inbox. An entry says what happened and when; it holds no name, time or place of the visit, so
/// opening it loads the appointment (which the server only shows to the people it concerns).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key, this.asProvider = false});

  /// Opens appointments with the professional's actions instead of the patient's.
  final bool asProvider;

  Future<void> _open(BuildContext context, WidgetRef ref, NotificationEntry entry) async {
    if (!entry.read) {
      // A failure to mark as read must not stop the person from opening the visit.
      try {
        await ref.read(notificationRepositoryProvider).markRead(entry.id);
        ref.invalidate(inboxProvider);
      } on Object {
        // ignored on purpose
      }
    }
    if (!context.mounted) return;
    final screen = _screenFor(entry);
    if (screen == null) {
      // A clinician's "ready" entry names a referral, which is read from its visit.
      if (entry.kind == NotificationKind.labResultReady || entry.kind == NotificationKind.imagingResultReady) {
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.ntfOpenFromVisit)));
      }
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  /// Where an entry leads. The screen loads what it shows from the server, which checks who is asking. A kind this
  /// app does not know leads nowhere rather than to a wrong screen.
  Widget? _screenFor(NotificationEntry entry) => switch (entry.kind) {
    NotificationKind.labResultReady => asProvider ? null : const MyLabScreen(),
    NotificationKind.imagingResultReady => asProvider ? null : const MyImagingScreen(),
    NotificationKind.labResultCritical || NotificationKind.imagingResultCritical => const CriticalResultsScreen(),
    NotificationKind.labCriticalUnacknowledged => const LabQueueScreen(canAuthorise: true),
    NotificationKind.imagingCriticalUnacknowledged => const ImagingQueueScreen(reporter: true),
    NotificationKind.unknown => null,
    NotificationKind.appointmentRequested ||
    NotificationKind.appointmentConfirmed ||
    NotificationKind.appointmentDeclined ||
    NotificationKind.appointmentCancelled ||
    NotificationKind.appointmentExpired ||
    NotificationKind.appointmentRescheduleRequested ||
    NotificationKind.appointmentRescheduled ||
    NotificationKind.appointmentCheckedIn ||
    NotificationKind.appointmentProviderArrived ||
    NotificationKind.appointmentPaymentRequired ||
    NotificationKind.appointmentPaid ||
    NotificationKind.appointmentReminder => AppointmentDetailsScreen(
      appointmentId: entry.subjectId,
      asProvider: asProvider,
    ),
  };

  Future<void> _markAll(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(notificationRepositoryProvider).markAllRead();
      ref.invalidate(inboxProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(inboxProvider);
    final unread = value.asData?.value.unread ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notificationsTitle),
        actions: [if (unread > 0) TextButton(onPressed: () => _markAll(context, ref), child: Text(l.markAllRead))],
      ),
      body: AsyncBody<Inbox>(
        value: value,
        onRetry: () => ref.invalidate(inboxProvider),
        data: (inbox) {
          if (inbox.items.isEmpty) {
            return EmptyView(
              icon: Icons.notifications_none,
              title: l.notificationsEmptyTitle,
              message: l.notificationsEmptyBody,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(inboxProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: inbox.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
              itemBuilder: (context, i) {
                final e = inbox.items[i];
                final colors = toneColors(context, _tone(e.kind));
                return SoftCard(
                  // An unread entry is tinted and bold; the dot and the label say "unread" without colour.
                  color: e.read ? Colors.white : AfyaColors.tint,
                  onTap: () => _open(context, ref, e),
                  child: Row(
                    children: [
                      CircleIcon(
                        _icon(e.kind),
                        size: 46,
                        background: e.read ? colors.background : Colors.white,
                        color: colors.foreground,
                      ),
                      const SizedBox(width: AfyaSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.kind.label(l),
                              style: Theme.of(
                                context,
                              ).textTheme.titleSmall?.copyWith(fontWeight: e.read ? FontWeight.w500 : FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Fmt.dayAndTime(context, e.createdAt),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkHint),
                            ),
                          ],
                        ),
                      ),
                      if (!e.read)
                        Semantics(
                          label: l.unread,
                          child: const Icon(Icons.circle, size: 12, color: AfyaColors.primary),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  static Tone _tone(NotificationKind kind) => switch (kind) {
    NotificationKind.appointmentConfirmed ||
    NotificationKind.appointmentCheckedIn ||
    NotificationKind.appointmentProviderArrived ||
    NotificationKind.appointmentPaid => Tone.success,
    NotificationKind.appointmentPaymentRequired => Tone.warning,
    NotificationKind.appointmentDeclined ||
    NotificationKind.appointmentCancelled ||
    NotificationKind.appointmentExpired => Tone.danger,
    NotificationKind.appointmentRequested ||
    NotificationKind.appointmentRescheduleRequested ||
    NotificationKind.appointmentRescheduled ||
    NotificationKind.appointmentReminder => Tone.info,
    NotificationKind.labResultReady => Tone.success,
    NotificationKind.labResultCritical => Tone.danger,
    NotificationKind.labCriticalUnacknowledged => Tone.danger,
    NotificationKind.imagingResultReady => Tone.success,
    NotificationKind.imagingResultCritical => Tone.danger,
    NotificationKind.imagingCriticalUnacknowledged => Tone.danger,
    NotificationKind.unknown => Tone.neutral,
  };

  static IconData _icon(NotificationKind kind) => switch (kind) {
    NotificationKind.appointmentConfirmed => Icons.event_available,
    NotificationKind.appointmentCheckedIn => Icons.how_to_reg_outlined,
    NotificationKind.appointmentProviderArrived => Icons.directions_walk,
    NotificationKind.appointmentPaymentRequired => Icons.payments_outlined,
    NotificationKind.appointmentPaid => Icons.verified_outlined,
    NotificationKind.appointmentDeclined || NotificationKind.appointmentCancelled => Icons.event_busy,
    NotificationKind.appointmentExpired => Icons.timer_off_outlined,
    NotificationKind.appointmentReminder => Icons.alarm,
    NotificationKind.appointmentRescheduleRequested || NotificationKind.appointmentRescheduled => Icons.update,
    NotificationKind.appointmentRequested => Icons.event_note,
    NotificationKind.labResultReady => Icons.science_outlined,
    NotificationKind.labResultCritical => Icons.priority_high,
    NotificationKind.labCriticalUnacknowledged => Icons.phone_in_talk_outlined,
    NotificationKind.imagingResultReady => Icons.image_search_outlined,
    NotificationKind.imagingResultCritical => Icons.priority_high,
    NotificationKind.imagingCriticalUnacknowledged => Icons.phone_in_talk_outlined,
    NotificationKind.unknown => Icons.notifications_none,
  };
}
