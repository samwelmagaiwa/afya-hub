import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/appointment_models.dart';

/// The patient's own appointments and their dependants'. Nothing here is written to disk.
final myAppointmentsProvider = FutureProvider.autoDispose<List<Appointment>>((ref) {
  return ref.watch(appointmentRepositoryProvider).mine();
});

/// The appointments assigned to the signed-in professional.
final assignedAppointmentsProvider = FutureProvider.autoDispose<List<Appointment>>((ref) {
  return ref.watch(appointmentRepositoryProvider).assigned();
});

final appointmentProvider = FutureProvider.autoDispose.family<Appointment, String>((ref, id) {
  return ref.watch(appointmentRepositoryProvider).get(id);
});
