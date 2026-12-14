import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import 'appointment_card.dart';
import 'appointment_details_screen.dart';
import 'appointment_providers.dart';
import 'reschedule_screen.dart';

/// Upcoming, past and cancelled appointments (design one, screen 8). Used for the patient and, with [asProvider],
/// for the assigned professional. Upcoming cards of the patient carry Reschedule and Cancel.
class MyAppointmentsScreen extends ConsumerStatefulWidget {
  const MyAppointmentsScreen({super.key, this.asProvider = false});

  final bool asProvider;

  @override
  ConsumerState<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends ConsumerState<MyAppointmentsScreen> {
  int _tab = 0;

  Future<void> _cancel(Appointment a) async {
    final l = AppLocalizations.of(context);
    final late = a.startsAt.difference(DateTime.now().toUtc()) < const Duration(minutes: 120);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.cancelAppointmentTitle),
        content: Text(late ? l.cancelLateWarning : l.cancelAppointmentBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.cancelAppointmentYes)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(appointmentRepositoryProvider).cancel(a.id);
      ref.invalidate(myAppointmentsProvider);
      ref.invalidate(appointmentProvider(a.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  Future<void> _reschedule(Appointment a) async {
    final done = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => RescheduleScreen(appointment: a)));
    if (done == true) {
      ref.invalidate(myAppointmentsProvider);
      ref.invalidate(appointmentProvider(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final asProvider = widget.asProvider;
    final source = asProvider ? assignedAppointmentsProvider : myAppointmentsProvider;
    final value = ref.watch(source);
    return Scaffold(
      appBar: AppBar(title: Text(asProvider ? l.providerAppointmentsTitle : l.myAppointmentsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.s, AfyaSpacing.screen, AfyaSpacing.s),
            child: PillTabs(
              labels: [l.tabUpcoming, l.tabPast, l.tabCancelled],
              selected: _tab,
              onSelected: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: AsyncBody<List<Appointment>>(
              value: value,
              onRetry: () => ref.invalidate(source),
              data: (all) {
                final now = DateTime.now().toUtc();
                final upcoming = all.where((a) => a.status.isOpen && a.endsAt.isAfter(now)).toList()
                  ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
                final cancelled =
                    all
                        .where((a) => a.status == AppointmentStatus.cancelled || a.status == AppointmentStatus.expired)
                        .toList()
                      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
                final past = all.where((a) => !upcoming.contains(a) && !cancelled.contains(a)).toList()
                  ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
                final items = [upcoming, past, cancelled][_tab];
                return _List(
                  items: items,
                  asProvider: asProvider,
                  withActions: !asProvider && _tab == 0,
                  onRefresh: () => ref.refresh(source.future),
                  onReschedule: _reschedule,
                  onCancel: _cancel,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.items,
    required this.asProvider,
    required this.withActions,
    required this.onRefresh,
    required this.onReschedule,
    required this.onCancel,
  });

  final List<Appointment> items;
  final bool asProvider;
  final bool withActions;
  final Future<Object?> Function() onRefresh;
  final ValueChanged<Appointment> onReschedule;
  final ValueChanged<Appointment> onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (items.isEmpty) {
      return EmptyView(icon: Icons.event_outlined, title: l.noAppointmentsTitle, message: l.noAppointmentsBody);
    }
    final now = DateTime.now().toUtc();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.m - 4),
        itemBuilder: (context, i) {
          final a = items[i];
          final future = a.startsAt.isAfter(now);
          return AppointmentCard(
            appointment: a,
            forProvider: asProvider,
            onReschedule: withActions && future && a.status.canReschedule ? () => onReschedule(a) : null,
            onCancel: withActions && future && a.status.isOpen ? () => onCancel(a) : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AppointmentDetailsScreen(appointmentId: a.id, asProvider: asProvider),
              ),
            ),
          );
        },
      ),
    );
  }
}
