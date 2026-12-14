import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../provider/appointments/presentation/facility_checkin_screen.dart';
import 'facility_registration_screen.dart';

final myFacilitiesProvider = FutureProvider.autoDispose<List<Facility>>((ref) {
  return ref.watch(registrationRepositoryProvider).myFacilities();
});

/// The facilities the person belongs to, with their verification status. A verified facility opens its
/// check-in list for staff who may check people in.
class MyFacilitiesScreen extends ConsumerWidget {
  const MyFacilitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myFacilitiesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.myFacilitiesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FacilityRegistrationScreen())),
        icon: const Icon(Icons.add),
        label: Text(l.facilityRegisterTitle),
      ),
      body: AsyncBody<List<Facility>>(
        value: value,
        onRetry: () => ref.invalidate(myFacilitiesProvider),
        data: (facilities) {
          if (facilities.isEmpty) {
            return EmptyView(
              icon: Icons.local_hospital_outlined,
              title: l.myFacilitiesEmptyTitle,
              message: l.myFacilitiesEmptyBody,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myFacilitiesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              itemCount: facilities.length,
              separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
              itemBuilder: (context, i) {
                final f = facilities[i];
                final canOpen = f.status == FacilityStatus.verified && f.canCheckIn;
                return CardTile(
                  leading: const CircleIcon(Icons.local_hospital_outlined, size: 46),
                  title: f.displayName,
                  subtitle: '${f.facilityType.label(l)} · ${f.addressText}',
                  trailing: StatusChip(label: f.status.label(l), tone: f.status.tone),
                  onTap: canOpen
                      ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => FacilityCheckInScreen(facility: f)),
                          )
                      : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
