import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/payout_models.dart';

/// Earnings, the payout number and the payout history. All three are auto-disposed and kept in memory only: nothing
/// financial is written to disk, and each screen reads the server again.
final payoutBalanceProvider = FutureProvider.autoDispose<PayoutBalance>(
  (ref) => ref.watch(payoutRepositoryProvider).balance(),
);

final payoutAccountProvider = FutureProvider.autoDispose<PayoutAccount>(
  (ref) => ref.watch(payoutRepositoryProvider).account(),
);

final myPayoutsProvider = FutureProvider.autoDispose<List<Payout>>(
  (ref) => ref.watch(payoutRepositoryProvider).mine(),
);

/// Re-reads everything the earnings screen shows.
void refreshPayouts(WidgetRef ref) {
  ref.invalidate(payoutBalanceProvider);
  ref.invalidate(payoutAccountProvider);
  ref.invalidate(myPayoutsProvider);
}
