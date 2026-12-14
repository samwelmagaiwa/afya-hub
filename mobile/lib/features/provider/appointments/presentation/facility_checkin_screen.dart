import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';

final facilityAppointmentsProvider =
    FutureProvider.autoDispose.family<List<FacilityAppointment>, String>((ref, facilityId) {
  return ref.watch(appointmentRepositoryProvider).forFacility(facilityId);
});

/// Check patients in at a facility (design 26, the staff side). Only owner, administrator and staff of the
/// facility, or the assigned professional, may do this; the patient never checks themself in. The list shows
/// the patient's public reference only: no name, contact or address.
class FacilityCheckInScreen extends ConsumerStatefulWidget {
  const FacilityCheckInScreen({super.key, required this.facility});

  final Facility facility;

  @override
  ConsumerState<FacilityCheckInScreen> createState() => _FacilityCheckInScreenState();
}

class _FacilityCheckInScreenState extends ConsumerState<FacilityCheckInScreen> {
  final _busy = <String>{};

  Future<void> _checkIn(FacilityAppointment a) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(a.id));
    try {
      await ref.read(appointmentRepositoryProvider).checkIn(a.id);
      ref.invalidate(facilityAppointmentsProvider(widget.facility.id));
      messenger.showSnackBar(SnackBar(content: Text(l.checkInDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, conflict: l.checkInNotNow, ruleViolation: l.checkInNotNow))));
    } finally {
      if (mounted) setState(() => _busy.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final id = widget.facility.id;
    final value = ref.watch(facilityAppointmentsProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(l.checkInTitle)),
      body: AsyncBody<List<FacilityAppointment>>(
        value: value,
        onRetry: () => ref.invalidate(facilityAppointmentsProvider(id)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.event_busy_outlined, title: l.checkInEmptyTitle, message: l.checkInEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(facilityAppointmentsProvider(id).future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return SoftCard(
                    color: AfyaColors.tint,
                    child: Row(
                      children: [
                        const CircleIcon(Icons.local_hospital_outlined, size: 44, background: Colors.white),
                        const SizedBox(width: AfyaSpacing.m),
                        Expanded(
                          child: Text(
                            widget.facility.displayName,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final a = items[i - 1];
                final canCheckIn = a.status == AppointmentStatus.confirmed && a.mode == ServiceMode.facility;
                return SoftCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${Fmt.day(context, a.startsAt)} · ${Fmt.range(context, a.startsAt, a.endsAt)}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            StatusChip(label: a.status.label(l), tone: a.status.tone),
                          ],
                        ),
                        const SizedBox(height: AfyaSpacing.xs),
                        Text('${a.family.label(l)} · ${a.providerName}'),
                        Text(l.patientReference(a.subjectPublicId)),
                        if (canCheckIn) ...[
                          const SizedBox(height: AfyaSpacing.s),
                          BusyButton(
                            label: l.checkInAction,
                            busy: _busy.contains(a.id),
                            onPressed: () => _checkIn(a),
                          ),
                        ],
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
}
