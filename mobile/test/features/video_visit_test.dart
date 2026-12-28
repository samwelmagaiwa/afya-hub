import 'dart:async';
import 'dart:convert';

import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/features/common/telehealth/data/telehealth_repository.dart';
import 'package:afya_hub/features/common/telehealth/data/video_engine.dart';
import 'package:afya_hub/features/common/telehealth/presentation/video_visit_screen.dart';
import 'package:afya_hub/features/patient/appointments/presentation/appointment_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

Map<String, Object?> joinJson(String token) => {
  'appId': 'app', 'channel': 'channel', 'uid': 4000000001, 'otherUid': 7, 'token': token,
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

  testWidgets('only a confirmed video appointment offers the way in', (tester) async {
    for (final (status, mode, offered) in [
      ('CONFIRMED', 'TELE_CONSULT', true),
      ('PENDING_PROVIDER', 'TELE_CONSULT', false),
      ('CONFIRMED', 'FACILITY', false),
    ]) {
      final backend = FakeBackend()..json('GET /api/v1/appointments/a1', appointmentJson(status: status, mode: mode));
      await pumpScreen(tester, AppointmentDetailsScreen(key: UniqueKey(), appointmentId: 'a1'), backend);
      await tester.pumpAndSettle();
      expect(find.text('Open video visit'), offered ? findsOneWidget : findsNothing, reason: '$status $mode');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
