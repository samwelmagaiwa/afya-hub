import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/pharmacy_models.dart';

/// Loaded when a screen opens and dropped when it closes: what was prescribed and dispensed is health information.
final myPharmacySharesProvider = FutureProvider.autoDispose<List<PharmacyShare>>(
  (ref) => ref.watch(pharmacyRepositoryProvider).mine(),
);
