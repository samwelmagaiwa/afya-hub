import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';

/// Loaded when a screen opens and dropped when it closes. Every read is audited by the server.
final encounterEpisodeProvider = FutureProvider.autoDispose.family<CareEpisode?, String>((ref, encounterId) async {
  try {
    return await ref.watch(followUpRepositoryProvider).episodeOfEncounter(encounterId);
  } on ApiFailure catch (e) {
    // No plan yet. A consultation that is not the caller's also answers 404, and opening one then fails the same way.
    if (e.kind == FailureKind.notFound) return null;
    rethrow;
  }
});

final assignedFollowUpsProvider = FutureProvider.autoDispose.family<List<FollowUp>, FollowUpStatus?>(
  (ref, status) => ref.watch(followUpRepositoryProvider).assigned(status: status),
);
