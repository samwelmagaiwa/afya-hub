import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../provider/consultations/presentation/encounter_screen.dart';
import '../../../common/payments/presentation/payment_screen.dart';
import '../../../common/telehealth/presentation/video_visit_screen.dart';
import 'appointment_providers.dart';
import 'reschedule_screen.dart';

/// One appointment (designs 17, 18, 19). The patient can cancel and reschedule; the assigned professional can
/// accept, decline, ask to reschedule, check in, start the consultation and record the outcome. Which buttons are
/// shown only follows the status; the server decides what is allowed.
class AppointmentDetailsScreen extends ConsumerStatefulWidget {
  const AppointmentDetailsScreen({super.key, required this.appointmentId, this.asProvider = false});

  final String appointmentId;
  final bool asProvider;

  @override
  ConsumerState<AppointmentDetailsScreen> createState() => _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends ConsumerState<AppointmentDetailsScreen> {
  bool _busy = false;
  String? _error;

  Future<bool> _confirm(String title, String body, String yes) async {
    final l = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _run(Future<Object?> Function() action, {String? conflict, String? ruleViolation}) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(appointmentProvider(widget.appointmentId));
      ref.invalidate(myAppointmentsProvider);
      ref.invalidate(assignedAppointmentsProvider);
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, conflict: conflict, ruleViolation: ruleViolation));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(Appointment a) async {
    final l = AppLocalizations.of(context);
    final late = a.startsAt.difference(DateTime.now().toUtc()) < const Duration(minutes: 120);
    final ok = await _confirm(
      l.cancelAppointmentTitle,
      late ? l.cancelLateWarning : l.cancelAppointmentBody,
      l.cancelAppointmentYes,
    );
    if (!ok) return;
    await _run(() => ref.read(appointmentRepositoryProvider).cancel(a.id));
  }

  Future<void> _decide(Appointment a, {required bool accept}) async {
    final l = AppLocalizations.of(context);
    if (!accept) {
      final ok = await _confirm(l.declineTitle, l.declineBody, l.declineYes);
      if (!ok) return;
    }
    await _run(
      () => ref.read(appointmentRepositoryProvider).decide(a.id, accept: accept),
      conflict: l.decisionConflict,
      ruleViolation: l.decisionRule,
    );
  }

  Future<void> _startEncounter(Appointment a) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final encounter = await ref.read(encounterRepositoryProvider).start(a.id);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EncounterScreen(encounterId: encounter.id)));
      // The consultation was left open or completed there: show the appointment as it is now.
      if (mounted) {
        ref.invalidate(appointmentProvider(widget.appointmentId));
        ref.invalidate(assignedAppointmentsProvider);
      }
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, conflict: l.encounterStartConflict, ruleViolation: l.encounterStartRule));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(appointmentProvider(widget.appointmentId));
    return Scaffold(
      appBar: AppBar(title: Text(l.appointmentDetailsTitle)),
      body: AsyncBody<Appointment>(
        value: value,
        onRetry: () => ref.invalidate(appointmentProvider(widget.appointmentId)),
        data: (a) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            _Header(appointment: a, asProvider: widget.asProvider),
            const SizedBox(height: AfyaSpacing.m),
            SoftCard(
              child: Column(
                children: [
                  DetailRow(icon: Icons.calendar_today_outlined, label: l.labelDate, value: Fmt.day(context, a.startsAt)),
                  DetailRow(icon: Icons.schedule, label: l.labelTime, value: Fmt.range(context, a.startsAt, a.endsAt)),
                  DetailRow(
                    icon: Icons.medical_services_outlined,
                    label: l.labelService,
                    value: '${a.family.label(l)} · ${a.mode.label(l)}',
                  ),
                  DetailRow(icon: Icons.local_hospital_outlined, label: l.labelFacility, value: a.facilityName),
                  if (a.facilityAddress != null && !a.isHomeVisit)
                    DetailRow(icon: Icons.place_outlined, label: l.labelAddress, value: a.facilityAddress!),
                  if (a.visitAddress != null)
                    DetailRow(icon: Icons.home_outlined, label: l.labelVisitAddress, value: a.visitAddress!),
                  if (a.isHomeVisit && a.equipmentModel != null)
                    DetailRow(icon: Icons.handyman_outlined, label: l.labelEquipment, value: a.equipmentModel!.label(l)),
                  DetailRow(icon: Icons.badge_outlined, label: l.labelPatientRef, value: a.subject.publicId),
                  if (a.statusReason != null)
                    DetailRow(icon: Icons.info_outline, label: l.labelReason, value: a.statusReason!.label(l)),
                ],
              ),
            ),
            if (a.price != null) ...[const SizedBox(height: AfyaSpacing.s), PriceCard(price: a.price!)],
            if (a.status == AppointmentStatus.awaitingPayment && !widget.asProvider) ...[
              const SizedBox(height: AfyaSpacing.s),
              InlineMessage(
                a.paymentDueAt == null ? l.payNeededNote : l.payDueBy(Fmt.dayAndTime(context, a.paymentDueAt!)),
                tone: Tone.warning,
              ),
            ],
            if (a.rescheduledFrom != null) ...[
              const SizedBox(height: AfyaSpacing.s),
              InlineMessage(l.rescheduledNote, tone: Tone.info),
            ],
            if (a.status == AppointmentStatus.pendingProvider && !widget.asProvider) ...[
              const SizedBox(height: AfyaSpacing.s),
              InlineMessage(l.waitingForProvider, tone: Tone.warning),
            ],
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.m),
            ..._actions(context, a),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Appointment a) {
    final l = AppLocalizations.of(context);
    final buttons = <Widget>[];
    final isFuture = a.startsAt.isAfter(DateTime.now().toUtc());
    if (widget.asProvider) {
      if (a.status == AppointmentStatus.pendingProvider) {
        buttons
          ..add(BusyButton(label: l.accept, busy: _busy, onPressed: () => _decide(a, accept: true)))
          ..add(OutlinedButton(onPressed: _busy ? null : () => _decide(a, accept: false), child: Text(l.decline)));
      }
      if (a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.checkedIn) {
        buttons.add(BusyButton(label: l.startConsultation, busy: _busy, onPressed: () => _startEncounter(a)));
        if (a.status == AppointmentStatus.confirmed && a.mode == ServiceMode.facility) {
          buttons.add(OutlinedButton(
            onPressed: _busy ? null : () => _run(() => ref.read(appointmentRepositoryProvider).checkIn(a.id), ruleViolation: l.checkInNotNow, conflict: l.checkInNotNow),
            child: Text(l.checkInAction),
          ));
        }
        if (isFuture) {
          buttons.add(OutlinedButton(
            onPressed: _busy ? null : () => _run(() => ref.read(appointmentRepositoryProvider).requestReschedule(a.id)),
            child: Text(l.askToReschedule),
          ));
        }
        if (!isFuture) {
          buttons.add(OutlinedButton(
            onPressed: _busy ? null : () => _run(() => ref.read(appointmentRepositoryProvider).recordOutcome(a.id, completed: false), conflict: l.outcomeConflict, ruleViolation: l.outcomeConflict),
            child: Text(l.markNoShow),
          ));
        }
      }
      // Starting again returns the consultation that is already open.
      if (a.status == AppointmentStatus.inProgress) {
        buttons.add(BusyButton(label: l.resumeConsultation, busy: _busy, onPressed: () => _startEncounter(a)));
      }
      if (a.status == AppointmentStatus.confirmed && a.isHomeVisit) {
        buttons.add(OutlinedButton(
          onPressed: _busy ? null : () => _run(() => ref.read(appointmentRepositoryProvider).recordArrival(a.id), ruleViolation: l.arrivalNotNow, conflict: l.arrivalNotNow),
          child: Text(l.arrivalAction),
        ));
      }
      if (a.status.isOpen && a.status != AppointmentStatus.pendingProvider && isFuture) {
        buttons.add(TextButton(onPressed: _busy ? null : () => _cancel(a), child: Text(l.cancelAppointmentTitle)));
      }
    } else {
      if (a.status == AppointmentStatus.awaitingPayment) {
        buttons.add(
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => PaymentScreen(appointment: a)));
                    if (context.mounted) ref.invalidate(appointmentProvider(a.id));
                  },
            child: Text(l.payCta),
          ),
        );
      }
      if (a.status.canReschedule && isFuture) {
        buttons.add(OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  final done = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => RescheduleScreen(appointment: a)),
                  );
                  if (done == true && context.mounted) {
                    ref.invalidate(appointmentProvider(a.id));
                    ref.invalidate(myAppointmentsProvider);
                  }
                },
          child: Text(l.reschedule),
        ));
      }
      if (a.status.isOpen && isFuture) {
        buttons.add(BusyButton(label: l.cancelAppointmentTitle, busy: _busy, destructive: true, onPressed: () => _cancel(a)));
      }
      if (a.status == AppointmentStatus.confirmed && a.mode == ServiceMode.facility) {
        buttons.add(InlineMessage(l.checkInByStaff, tone: Tone.info));
      }
    }
    // The same way in for both sides; the server decides which side the person is on and whether it is time. A visit
    // stays open when its consultation record is completed, so there is a way back until its time is over (the
    // server's default of 30 minutes after the end; the server decides).
    final recordCompleted = a.status == AppointmentStatus.completed;
    final videoReady = a.mode == ServiceMode.teleConsult &&
        (a.status == AppointmentStatus.confirmed ||
            a.status == AppointmentStatus.checkedIn ||
            a.status == AppointmentStatus.inProgress ||
            recordCompleted && DateTime.now().toUtc().isBefore(a.endsAt.add(const Duration(minutes: 30))));
    if (videoReady) {
      buttons.insert(
        0,
        FilledButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => VideoVisitScreen(appointmentId: a.id, recordCompleted: recordCompleted),
                    ),
                  );
                  if (context.mounted) ref.invalidate(appointmentProvider(a.id));
                },
          icon: const Icon(Icons.videocam_outlined),
          label: Text(l.videoVisitOpen),
        ),
      );
    }
    return [
      for (final b in buttons) ...[b, const SizedBox(height: AfyaSpacing.s)],
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.appointment, required this.asProvider});

  final Appointment appointment;
  final bool asProvider;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = appointment;
    return GradientHeaderCard(
      leading: asProvider
          ? const CircleIcon(Icons.person_outline, size: 44, background: Colors.white)
          : Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: InitialsAvatar(name: a.providerName, radius: 20),
            ),
      title: asProvider ? l.patientReference(a.subject.publicId) : a.providerName,
      subtitle: Fmt.dayAndTime(context, a.startsAt),
      trailing: StatusChip(label: a.status.label(l), tone: a.status.tone),
    );
  }
}
