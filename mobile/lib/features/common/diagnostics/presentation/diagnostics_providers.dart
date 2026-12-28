import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/diagnostics_models.dart';

/// Loaded when a screen opens and dropped when it closes: results are health information, and every read is audited.
final myLabOrdersProvider = FutureProvider.autoDispose<List<LabOrder>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).myLabOrders(),
);

final myImagingOrdersProvider = FutureProvider.autoDispose<List<ImagingOrder>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).myImagingOrders(),
);

final encounterLabOrdersProvider = FutureProvider.autoDispose.family<List<LabOrder>, String>(
  (ref, encounterId) => ref.watch(diagnosticsRepositoryProvider).encounterLabOrders(encounterId),
);

final encounterImagingOrdersProvider = FutureProvider.autoDispose.family<List<ImagingOrder>, String>(
  (ref, encounterId) => ref.watch(diagnosticsRepositoryProvider).encounterImagingOrders(encounterId),
);
