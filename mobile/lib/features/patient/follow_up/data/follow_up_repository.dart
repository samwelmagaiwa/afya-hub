import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/models/json_helpers.dart';

/// Follow-up after a visit, for both sides. The server decides who may do what; nothing is kept on the phone.
class FollowUpRepository {
  FollowUpRepository(this._api);
  final ApiClient _api;

  List<FollowUp> _items(Json j) => objectList(j, 'items', FollowUp.fromJson);

  // ---- the patient ----

  Future<List<FollowUp>> mine() => _api.getObject('/api/v1/patients/me/follow-ups', _items, query: {'size': '50'});

  Future<FollowUp> get(String id) => _api.getObject('/api/v1/follow-ups/$id', FollowUp.fromJson);

  /// Once only, while it is due.
  Future<FollowUp> answer(String id, List<FollowUpAnswer> answers) => _api.postObject(
    '/api/v1/follow-ups/$id/responses',
    FollowUp.fromJson,
    body: {
      'answers': [for (final a in answers) a.toJson()],
    },
  );

  // ---- the clinician ----

  Future<List<FollowUp>> assigned({FollowUpStatus? status}) => _api.getObject(
    '/api/v1/professionals/me/follow-ups',
    _items,
    query: {'status': status?.wire, 'size': '50'},
  );

  /// 404 when the consultation has no episode (or is not the caller's).
  Future<CareEpisode> episodeOfEncounter(String encounterId) =>
      _api.getObject('/api/v1/encounters/$encounterId/care-episode', CareEpisode.fromJson);

  Future<CareEpisode> episode(String id) => _api.getObject('/api/v1/care-episodes/$id', CareEpisode.fromJson);

  Future<CareEpisode> openEpisode(String encounterId, String title) => _api.postObject(
    '/api/v1/encounters/$encounterId/care-episode',
    CareEpisode.fromJson,
    body: {'title': title},
  );

  Future<FollowUp> schedule(
    String episodeId, {
    required DateTime dueAt,
    required List<QuestionDraft> questions,
    required String idempotencyKey,
  }) => _api.postObject(
    '/api/v1/care-episodes/$episodeId/follow-ups',
    FollowUp.fromJson,
    idempotencyKey: idempotencyKey,
    body: {
      'dueAt': dueAt.toUtc().toIso8601String(),
      'questions': [for (final q in questions) q.toJson()],
    },
  );

  Future<CareEpisode> closeEpisode(String id) =>
      _api.postObject('/api/v1/care-episodes/$id/closure', CareEpisode.fromJson);

  Future<FollowUp> cancel(String id) => _api.postObject('/api/v1/follow-ups/$id/cancellation', FollowUp.fromJson);

  Future<FollowUp> review(String id, {required ReviewAction action, String? note}) {
    if (!ReviewAction.sendable.contains(action)) {
      throw ArgumentError.value(action, 'action', 'not a value that can be sent');
    }
    return _api.postObject(
      '/api/v1/follow-ups/$id/review',
      FollowUp.fromJson,
      body: {'action': action.wire, if (note != null && note.isNotEmpty) 'note': note},
    );
  }
}
