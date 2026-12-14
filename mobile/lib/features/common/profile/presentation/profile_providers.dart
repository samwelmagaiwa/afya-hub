import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/account_models.dart';

/// Read again each time the screen opens; none of it is stored on the phone.
final dependantsProvider = FutureProvider.autoDispose<List<Dependant>>((ref) {
  return ref.watch(accountRepositoryProvider).dependants();
});

final consentsProvider = FutureProvider.autoDispose<List<Consent>>((ref) {
  return ref.watch(accountRepositoryProvider).consents();
});
