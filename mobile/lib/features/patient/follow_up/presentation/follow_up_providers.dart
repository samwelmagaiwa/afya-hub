import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../shared/models/follow_up_models.dart';

/// Loaded when a screen opens and dropped when it closes: answers are health information and are never cached.
final myFollowUpsProvider = FutureProvider.autoDispose<List<FollowUp>>(
  (ref) => ref.watch(followUpRepositoryProvider).mine(),
);

final followUpProvider = FutureProvider.autoDispose.family<FollowUp, String>(
  (ref, id) => ref.watch(followUpRepositoryProvider).get(id),
);
