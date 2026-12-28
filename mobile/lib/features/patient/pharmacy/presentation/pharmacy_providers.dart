import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/models/pharmacy_models.dart';

/// Loaded when a screen opens and dropped when it closes: what was prescribed and dispensed is health information.
final myPharmacySharesProvider = FutureProvider.autoDispose<List<PharmacyShare>>(
  (ref) => ref.watch(pharmacyRepositoryProvider).mine(),
);

final myOrdersProvider = FutureProvider.autoDispose<List<PharmacyOrder>>(
  (ref) => ref.watch(pharmacyRepositoryProvider).myOrders(),
);

/// Holds the handover code while the screen is open, and is dropped with it.
final myOrderProvider = FutureProvider.autoDispose.family<PharmacyOrder, String>(
  (ref, id) => ref.watch(pharmacyRepositoryProvider).myOrder(id),
);
