import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';
import '../../../../shared/widgets/state_views.dart';
import 'appointment_card.dart';
import 'appointment_details_screen.dart';
import 'appointment_providers.dart';

/// Upcoming, past and cancelled appointments (design 17). Used for the patient and, with [asProvider], for the
/// assigned professional.
class MyAppointmentsScreen extends ConsumerWidget {
  const MyAppointmentsScreen({super.key, this.asProvider = false});

  final bool asProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final source = asProvider ? assignedAppointmentsProvider : myAppointmentsProvider;
    final value = ref.watch(source);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(asProvider ? l.providerAppointmentsTitle : l.myAppointmentsTitle),
          bottom: TabBar(tabs: [Tab(text: l.tabUpcoming), Tab(text: l.tabPast), Tab(text: l.tabCancelled)]),
        ),
        body: AsyncBody<List<Appointment>>(
          value: value,
          onRetry: () => ref.invalidate(source),
          data: (all) {
            final now = DateTime.now().toUtc();
            final upcoming = all.where((a) => a.status.isOpen && a.endsAt.isAfter(now)).toList()
              ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
            final cancelled = all
                .where((a) => a.status == AppointmentStatus.cancelled || a.status == AppointmentStatus.expired)
                .toList()
              ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
            final past = all
                .where((a) => !upcoming.contains(a) && !cancelled.contains(a))
                .toList()
              ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
            return TabBarView(
              children: [
                _List(items: upcoming, asProvider: asProvider, onRefresh: () => ref.refresh(source.future)),
                _List(items: past, asProvider: asProvider, onRefresh: () => ref.refresh(source.future)),
                _List(items: cancelled, asProvider: asProvider, onRefresh: () => ref.refresh(source.future)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.items, required this.asProvider, required this.onRefresh});

  final List<Appointment> items;
  final bool asProvider;
  final Future<Object?> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (items.isEmpty) {
      return EmptyView(icon: Icons.event_outlined, title: l.noAppointmentsTitle, message: l.noAppointmentsBody);
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
        itemBuilder: (context, i) => AppointmentCard(
          appointment: items[i],
          forProvider: asProvider,
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => AppointmentDetailsScreen(appointmentId: items[i].id, asProvider: asProvider),
          )),
        ),
      ),
    );
  }
}
