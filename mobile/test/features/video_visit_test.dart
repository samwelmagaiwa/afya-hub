import 'dart:async';
import 'dart:convert';

import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/features/common/telehealth/data/telehealth_repository.dart';
import 'package:afya_hub/features/common/telehealth/data/video_engine.dart';
import 'package:afya_hub/features/common/telehealth/presentation/video_visit_screen.dart';
import 'package:afya_hub/features/patient/appointments/presentation/appointment_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../support/fake_backend.dart';

/// Stands in for the video SDK: it records what the screen asked of it.
class FakeEngine implements VideoEngine {
  final calls = <String>[];
  final _events = StreamController<VideoEvent>.broadcast();
  bool allowed = true;
  JoinDetails? joined;
  Completer<void>? holdJoin;
  bool failJoin = false;

  void emit(VideoEvent event) => _events.add(event);

  @override
  bool get available => true;
  @override
  Future<bool> requestPermissions() async => allowed;
  @override
  Stream<VideoEvent> get events => _events.stream;
  @override
  Future<void> join(JoinDetails details) async {
    joined = details;
    calls.add('join');
    if (failJoin) throw StateError('no connection');
    await holdJoin?.future;
  }

  @override
  Future<void> renew(String token) async => calls.add('renew $token');
  @override
  Future<void> watch(int otherUid) async => calls.add('watch $otherUid');
  @override
  Future<void> setMicrophone(bool on) async => calls.add('mic $on');
  @override
  Future<void> setCamera(bool on) async => calls.add('camera $on');
  @override
  Widget remoteView() => const Text('REMOTE');
  @override
  Widget localView() => const SizedBox.shrink();
  @override
  Future<void> leave() async => calls.add('leave');
}

const _base = '/api/v1/telehealth/sessions';

Map<String, Object?> visitJson({String role = 'PATIENT', String patient = 'ABSENT', String status = 'OPEN', String? outcome}) => {
  'id': 's1',
  'appointmentId': 'a1',
  'status': status,
  'yourRole': role,
  'patientState': patient,
  'providerName': 'Dr Amina Mushi',
  'patientPublicId': 'PTZ-ABCDE-FGHJK',
  'startsAt': DateTime.now().toUtc().toIso8601String(),
  'endsAt': DateTime.now().toUtc().add(const Duration(minutes: 30)).toIso8601String(),
  'joinOpensAt': DateTime.now().toUtc().toIso8601String(),
  'joinClosesAt': DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String(),
  'outcome': outcome,
};

Map<String, Object?> joinJson(String token, {int otherUid = 7}) => {
  'appId': 'app', 'channel': 'channel', 'uid': 4000000001, 'otherUid': otherUid, 'token': token,
  'expiresAt': DateTime.now().toUtc().add(const Duration(minutes: 10)).toIso8601String(),
  'mediaEncryptionMode': 'AES_256_GCM2', 'mediaKey': 'a2V5', 'mediaSalt': 'c2FsdA==',
};

Future<void> open(WidgetTester tester, FakeBackend backend, VideoEngine engine) async {
  await pumpScreen(tester, const VideoVisitScreen(appointmentId: 'a1'), backend,
      overrides: [videoEngineProvider.overrideWithValue(engine)]);
  await tester.pumpAndSettle();
}

/// Lets the next poll happen.
Future<void> tick(WidgetTester tester) async {
  await tester.pump(videoVisitPollInterval);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the patient must accept the limits and say where they are before waiting', (tester) async {
    final backend = FakeBackend()
      ..json('POST $_base', visitJson())
      ..json('POST $_base/s1/waiting-room', visitJson(patient: 'WAITING'))
      ..json('GET $_base/s1', visitJson(patient: 'WAITING'));
    await open(tester, backend, FakeEngine());

    expect(find.textContaining('cannot examine you'), findsOneWidget);
    expect(find.text('Emergency help'), findsOneWidget);
    await tester.tap(find.text('Enter the waiting room'));
    await tester.pump();
    expect(backend.sent('POST', '$_base/s1/waiting-room'), isEmpty);

    await tester.tap(find.text('I understand what a video visit cannot do'));
    await tester.tap(find.text('I am in Tanzania right now'));
    await tester.pump();
    await tester.tap(find.text('Enter the waiting room'));
    await tester.pumpAndSettle();
    expect(jsonDecode(backend.sent('POST', '$_base/s1/waiting-room').single.body),
        {'limitationsAcknowledged': true, 'inTanzania': true});
    expect(find.textContaining('Waiting for Dr Amina Mushi'), findsOneWidget);
    expect(find.text('Join the video'), findsNothing);
  });

  testWidgets('an admitted patient joins, renews the token, and is out as soon as the server says so', (tester) async {
    var state = 'ADMITTED';
    var tokens = 0;
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..on('GET $_base/s1', (_) => jsonResponse(visitJson(patient: state)))
      ..on('POST $_base/s1/join-token', (_) => jsonResponse(joinJson('t${++tokens}')));
    await open(tester, backend, engine);

    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();
    expect(engine.joined!.uid, 4000000001);
    expect(engine.joined!.toString(), isNot(contains('t1')));

    engine.emit(VideoEvent.otherJoined);
    await tester.pumpAndSettle();
    expect(find.text('REMOTE'), findsOneWidget);
    engine.emit(VideoEvent.tokenExpiring);
    await tester.pumpAndSettle();
    expect(engine.calls, contains('renew t2'));

    state = 'ABSENT'; // removed by the clinician
    await tick(tester);
    expect(engine.calls.last, 'leave');
    expect(find.text('REMOTE'), findsNothing);
    expect(find.text('Enter the waiting room'), findsOneWidget);
  });

  testWidgets('a refused renewal ends the call', (tester) async {
    var refused = false;
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..on('POST $_base/s1/join-token', (_) => refused ? problem(422) : jsonResponse(joinJson('t1')));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();
    refused = true;
    engine.emit(VideoEvent.tokenExpiring);
    await tester.pumpAndSettle();
    expect(engine.calls, contains('leave'));
    expect(engine.calls.where((c) => c.startsWith('renew')), isEmpty);
  });

  testWidgets('a renewal that fails for a moment is tried again and the call goes on', (tester) async {
    var asked = 0;
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..on('POST $_base/s1/join-token', (_) => ++asked == 2 ? problem(503) : jsonResponse(joinJson('t$asked')));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();

    engine.emit(VideoEvent.tokenExpiring);
    await tester.pumpAndSettle();
    await tester.pump(videoRenewRetryDelays.first);
    await tester.pumpAndSettle();
    expect(engine.calls, contains('renew t3'));
    expect(engine.calls, isNot(contains('leave')));
    expect(find.byIcon(Icons.call_end), findsOneWidget);
  });

  testWidgets('a renewal that keeps failing ends the call and says so', (tester) async {
    var down = false;
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..on('POST $_base/s1/join-token', (_) => down ? problem(503) : jsonResponse(joinJson('t1')));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();

    down = true;
    engine.emit(VideoEvent.tokenExpiring);
    await tester.pumpAndSettle();
    for (final wait in videoRenewRetryDelays) {
      expect(engine.calls, isNot(contains('leave')));
      await tester.pump(wait);
      await tester.pumpAndSettle();
    }
    expect(backend.sent('POST', '$_base/s1/join-token'), hasLength(2 + videoRenewRetryDelays.length));
    expect(engine.calls.last, 'leave');
    expect(find.text('You were disconnected from the video.'), findsOneWidget);
  });

  testWidgets('a patient let back in is looked for under the new number, without leaving the call', (tester) async {
    var state = 'ADMITTED';
    var patientNumber = 7;
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(role: 'PROVIDER', patient: 'ADMITTED'))
      ..on('GET $_base/s1', (_) => jsonResponse(visitJson(role: 'PROVIDER', patient: state)))
      ..on('POST $_base/s1/join-token', (_) => jsonResponse(joinJson('t1', otherUid: patientNumber)))
      ..on('POST $_base/s1/remove', (_) {
        state = 'ABSENT';
        patientNumber = 8;
        return jsonResponse(visitJson(role: 'PROVIDER', patient: state));
      });
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();
    expect(engine.calls, ['join']);

    await tester.tap(find.text('Remove the patient'));
    await tester.pumpAndSettle();
    expect(engine.calls, contains('watch 8'));
    state = 'WAITING';
    await tick(tester);
    expect(engine.calls.last, 'watch 8');
    expect(engine.calls, isNot(contains('leave')));
    expect(engine.calls.where((c) => c == 'join'), hasLength(1));
  });

  testWidgets('a late answer to an old poll does not drop the patient from the call', (tester) async {
    var polls = 0;
    final late = Completer<http.Response>();
    final engine = FakeEngine();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'WAITING'))
      ..on('GET $_base/s1', (_) => ++polls == 1 ? late.future : jsonResponse(visitJson(patient: 'ADMITTED')))
      ..json('POST $_base/s1/join-token', joinJson('t1'));
    await open(tester, backend, engine);
    await tick(tester); // the first poll gets no answer yet
    await tick(tester); // the second says: let in
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();

    late.complete(jsonResponse(visitJson(patient: 'WAITING')));
    await tester.pumpAndSettle();
    expect(engine.calls, ['join']);
    expect(find.byIcon(Icons.call_end), findsOneWidget);
  });

  testWidgets('a poll that was answered before an action took effect does not undo it', (tester) async {
    final removal = Completer<http.Response>();
    final stale = Completer<http.Response>();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(role: 'PROVIDER', patient: 'ADMITTED'))
      ..on('GET $_base/s1', (_) => stale.future)
      ..on('POST $_base/s1/remove', (_) => removal.future);
    await open(tester, backend, FakeEngine());

    await tester.tap(find.text('Remove the patient'));
    // A poll goes out while the removal is still under way. The join button spins meanwhile, so nothing can "settle".
    await tester.pump(videoVisitPollInterval);
    removal.complete(jsonResponse(visitJson(role: 'PROVIDER', patient: 'ABSENT')));
    await tester.pumpAndSettle();
    stale.complete(jsonResponse(visitJson(role: 'PROVIDER', patient: 'ADMITTED')));
    await tester.pumpAndSettle();
    expect(find.text('The patient is not in the waiting room yet.'), findsOneWidget);
  });

  testWidgets('ending as completed before the patient was let in says what to choose instead', (tester) async {
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(role: 'PROVIDER'))
      ..json('GET $_base/s1', visitJson(role: 'PROVIDER'))
      ..on('POST $_base/s1/end', (_) => problem(422));
    await open(tester, backend, FakeEngine());
    await tester.tap(find.text('End the visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultation completed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("I checked the patient's identity"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(find.textContaining('only end this way if the patient was let in'), findsOneWidget);
    expect(find.textContaining('15 minutes before'), findsNothing);
  });

  testWidgets('a visit the platform closed does not point to a visit record', (tester) async {
    for (final (outcome, says) in [
      ('WINDOW_CLOSED', 'time for this video visit is over'),
      ('APPOINTMENT_CHANGED', 'This video visit was closed'),
      ('PROVIDER_INELIGIBLE', 'This video visit was closed'),
      ('COMPLETED', 'See your visit record'),
    ]) {
      final backend = FakeBackend()..json('POST $_base', visitJson(status: 'ENDED', outcome: outcome));
      await pumpScreen(tester, VideoVisitScreen(key: UniqueKey(), appointmentId: 'a1'), backend,
          overrides: [videoEngineProvider.overrideWithValue(FakeEngine())]);
      await tester.pumpAndSettle();
      expect(find.textContaining(says), findsOneWidget, reason: outcome);
      if (outcome != 'COMPLETED') expect(find.textContaining('visit record'), findsNothing, reason: outcome);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('with the record completed and the visit over, it says the visit ended', (tester) async {
    final backend = FakeBackend()..on('POST $_base', (_) => problem(422));
    await pumpScreen(tester, const VideoVisitScreen(appointmentId: 'a1', recordCompleted: true), backend,
        overrides: [videoEngineProvider.overrideWithValue(FakeEngine())]);
    await tester.pumpAndSettle();
    expect(find.text('This video visit has ended.'), findsOneWidget);
  });

  testWidgets('a refused camera or microphone asks for no token and reports it', (tester) async {
    final engine = FakeEngine()..allowed = false;
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..on('POST $_base/s1/connection-problems', (_) => emptyResponse(204));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();
    expect(backend.sent('POST', '$_base/s1/join-token'), isEmpty);
    expect(jsonDecode(backend.sent('POST', '$_base/s1/connection-problems').single.body), {'problem': 'PERMISSION_DENIED'});
    expect(find.textContaining('Allow the camera'), findsOneWidget);
  });

  testWidgets('a join that fails leaves no call behind and is reported', (tester) async {
    final engine = FakeEngine()..failJoin = true;
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..json('POST $_base/s1/join-token', joinJson('t1'))
      ..on('POST $_base/s1/connection-problems', (_) => emptyResponse(204));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pumpAndSettle();
    expect(jsonDecode(backend.sent('POST', '$_base/s1/connection-problems').single.body), {'problem': 'JOIN_FAILED'});
    expect(find.text('Join the video'), findsOneWidget);
    expect(find.byIcon(Icons.call_end), findsNothing);
  });

  testWidgets('a removal that arrives while joining still leaves the call', (tester) async {
    final engine = FakeEngine()..holdJoin = Completer<void>();
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'))
      ..json('POST $_base/s1/join-token', joinJson('t1'));
    await open(tester, backend, engine);
    await tester.tap(find.text('Join the video'));
    await tester.pump();
    await tester.pump();
    engine.emit(VideoEvent.removed);
    // The join button spins until the join returns, so the screen cannot settle yet.
    await tester.pump();
    await tester.pump();
    engine.holdJoin!.complete();
    await tester.pumpAndSettle();
    expect(engine.calls, ['join', 'leave']);
    expect(find.byIcon(Icons.call_end), findsNothing);
  });

  testWidgets('a build without a video SDK says so and offers no join', (tester) async {
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(patient: 'ADMITTED'))
      ..json('GET $_base/s1', visitJson(patient: 'ADMITTED'));
    await open(tester, backend, const UnavailableVideoEngine());
    expect(find.textContaining('cannot make video calls yet'), findsOneWidget);
    expect(find.text('Join the video'), findsNothing);
  });

  testWidgets('the clinician lets the patient in and ends only after confirming identity', (tester) async {
    final backend = FakeBackend()
      ..json('POST $_base', visitJson(role: 'PROVIDER', patient: 'WAITING'))
      ..json('GET $_base/s1', visitJson(role: 'PROVIDER', patient: 'ADMITTED'))
      ..json('POST $_base/s1/admit', visitJson(role: 'PROVIDER', patient: 'ADMITTED'))
      ..json('POST $_base/s1/end', visitJson(role: 'PROVIDER', status: 'ENDED', outcome: 'COMPLETED'));
    await open(tester, backend, FakeEngine());

    await tester.tap(find.text('Let the patient in'));
    await tester.pumpAndSettle();
    expect(backend.sent('POST', '$_base/s1/admit'), hasLength(1));

    await tester.tap(find.text('End the visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultation completed'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(backend.sent('POST', '$_base/s1/end'), isEmpty, reason: 'identity not confirmed yet');

    await tester.tap(find.text("I checked the patient's identity"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(jsonDecode(backend.sent('POST', '$_base/s1/end').single.body), {'outcome': 'COMPLETED', 'identityConfirmed': true});
    expect(find.text('This video visit has ended.'), findsOneWidget);
  });

  testWidgets('only a video appointment whose visit can be open offers the way in', (tester) async {
    final now = DateTime.now().toUtc();
    for (final (status, mode, startsAt, offered) in [
      ('CONFIRMED', 'TELE_CONSULT', now, true),
      ('PENDING_PROVIDER', 'TELE_CONSULT', now, false),
      ('CONFIRMED', 'FACILITY', now, false),
      // A completed record leaves a way back into an open visit until its time is over.
      ('COMPLETED', 'TELE_CONSULT', now.subtract(const Duration(minutes: 20)), true),
      ('COMPLETED', 'TELE_CONSULT', now.subtract(const Duration(hours: 2)), false),
    ]) {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson(status: status, mode: mode, startsAt: startsAt));
      await pumpScreen(tester, AppointmentDetailsScreen(key: UniqueKey(), appointmentId: 'a1'), backend);
      await tester.pumpAndSettle();
      expect(find.text('Open video visit'), offered ? findsOneWidget : findsNothing, reason: '$status $mode $startsAt');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
