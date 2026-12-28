import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../shared/models/json_helpers.dart';

/// Where the patient is, as the server says. Only an admitted patient can get a join token.
enum PatientState {
  absent('ABSENT'),
  waiting('WAITING'),
  admitted('ADMITTED'),
  unknown('UNKNOWN');

  const PatientState(this.wire);
  final String wire;
  static PatientState parse(Object? raw) => values.firstWhere((v) => v.wire == raw, orElse: () => unknown);
}

@immutable
class VideoVisit {
  const VideoVisit({
    required this.id,
    required this.ended,
    required this.asProvider,
    required this.patientState,
    required this.providerName,
    required this.patientPublicId,
    this.patientRelationship,
    required this.startsAt,
    this.outcome,
  });

  factory VideoVisit.fromJson(Json j) => VideoVisit(
    id: reqString(j, 'id'),
    // Anything but OPEN is treated as ended.
    ended: reqString(j, 'status') != 'OPEN',
    asProvider: reqString(j, 'yourRole') == 'PROVIDER',
    patientState: PatientState.parse(j['patientState']),
    providerName: reqString(j, 'providerName'),
    patientPublicId: reqString(j, 'patientPublicId'),
    patientRelationship: optString(j, 'patientRelationship'),
    startsAt: reqDateTime(j, 'startsAt'),
    outcome: optString(j, 'outcome'),
  );

  final String id;
  final bool ended;
  final bool asProvider;
  final PatientState patientState;
  final String providerName;
  final String patientPublicId;
  final String? patientRelationship;
  final DateTime startsAt;
  final String? outcome;
}

/// What is needed to join, for this person, for a few minutes. It is held in memory only and never printed.
@immutable
class JoinDetails {
  const JoinDetails({
    required this.appId,
    required this.channel,
    required this.uid,
    required this.otherUid,
    required this.token,
    required this.mediaKey,
    required this.mediaSalt,
  });

  factory JoinDetails.fromJson(Json j) => JoinDetails(
    appId: reqString(j, 'appId'),
    channel: reqString(j, 'channel'),
    uid: reqInt(j, 'uid'),
    otherUid: reqInt(j, 'otherUid'),
    token: reqString(j, 'token'),
    mediaKey: reqString(j, 'mediaKey'),
    mediaSalt: reqString(j, 'mediaSalt'),
  );

  final String appId;
  final String channel;
  final int uid;

  /// The only other participant the app shows.
  final int otherUid;
  final String token;
  final String mediaKey;
  final String mediaSalt;

  @override
  String toString() => 'JoinDetails(redacted)';
}

/// The video visit routes. The app never chooses a channel, a participant number or a lifetime.
class TelehealthRepository {
  TelehealthRepository(this._api);
  final ApiClient _api;

  static const _base = '/api/v1/telehealth/sessions';

  Future<VideoVisit> open(String appointmentId) =>
      _api.postObject(_base, VideoVisit.fromJson, body: {'appointmentId': appointmentId});

  Future<VideoVisit> get(String id) => _api.getObject('$_base/$id', VideoVisit.fromJson);

  /// The patient accepted the limits of remote care and said they are in Tanzania.
  Future<VideoVisit> enterWaitingRoom(String id) => _api.postObject(
    '$_base/$id/waiting-room',
    VideoVisit.fromJson,
    body: const {'limitationsAcknowledged': true, 'inTanzania': true},
  );

  Future<VideoVisit> admit(String id) => _api.postObject('$_base/$id/admit', VideoVisit.fromJson);

  Future<VideoVisit> remove(String id) => _api.postObject('$_base/$id/remove', VideoVisit.fromJson);

  Future<JoinDetails> joinToken(String id) => _api.postObject('$_base/$id/join-token', JoinDetails.fromJson);

  Future<void> reportProblem(String id, String problem) =>
      _api.postNoContent('$_base/$id/connection-problems', body: {'problem': problem});

  Future<VideoVisit> end(String id, {required String outcome, required bool identityConfirmed}) => _api.postObject(
    '$_base/$id/end',
    VideoVisit.fromJson,
    body: {'outcome': outcome, 'identityConfirmed': identityConfirmed},
  );
}
