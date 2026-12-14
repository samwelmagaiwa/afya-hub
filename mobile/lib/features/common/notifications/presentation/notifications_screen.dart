import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/appointments/presentation/appointment_details_screen.dart';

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
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AppointmentDetailsScreen(appointmentId: entry.subjectId, asProvider: asProvider),
    ));
  }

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
        actions: [
          if (unread > 0) TextButton(onPressed: () => _markAll(context, ref), child: Text(l.markAllRead)),
        ],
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
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.background,
                      child: Icon(_icon(e.kind), color: colors.foreground),
                    ),
                    title: Text(
                      e.kind.label(l),
                      style: TextStyle(fontWeight: e.read ? FontWeight.w400 : FontWeight.w700),
                    ),
                    subtitle: Text(Fmt.dayAndTime(context, e.createdAt)),
                    trailing: e.read
                        ? null
                        : Semantics(
                            label: l.unread,
                            child: Icon(Icons.circle, size: 12, color: Theme.of(context).colorScheme.primary),
                          ),
                    onTap: () => _open(context, ref, e),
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
        NotificationKind.appointmentConfirmed || NotificationKind.appointmentCheckedIn => Tone.success,
        NotificationKind.appointmentDeclined ||
        NotificationKind.appointmentCancelled ||
        NotificationKind.appointmentExpired =>
          Tone.danger,
        NotificationKind.appointmentRequested ||
        NotificationKind.appointmentRescheduleRequested ||
        NotificationKind.appointmentRescheduled ||
        NotificationKind.appointmentReminder =>
          Tone.info,
        NotificationKind.unknown => Tone.neutral,
      };

  static IconData _icon(NotificationKind kind) => switch (kind) {
        NotificationKind.appointmentConfirmed => Icons.event_available,
        NotificationKind.appointmentCheckedIn => Icons.how_to_reg_outlined,
        NotificationKind.appointmentDeclined || NotificationKind.appointmentCancelled => Icons.event_busy,
        NotificationKind.appointmentExpired => Icons.timer_off_outlined,
        NotificationKind.appointmentReminder => Icons.alarm,
        NotificationKind.appointmentRescheduleRequested || NotificationKind.appointmentRescheduled => Icons.update,
        NotificationKind.appointmentRequested => Icons.event_note,
        NotificationKind.unknown => Icons.notifications_none,
      };
}
