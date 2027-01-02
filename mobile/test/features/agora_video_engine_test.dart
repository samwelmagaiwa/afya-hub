import 'dart:async';
import 'dart:convert';

import 'package:afya_hub/features/common/telehealth/data/agora_video_engine.dart';
import 'package:afya_hub/features/common/telehealth/data/telehealth_repository.dart';
import 'package:afya_hub/features/common/telehealth/data/video_engine.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the SDK's native engine and records every call. That the real one encrypts, filters and releases as
/// asked can only be shown on devices against a real project.
class FakeRtc implements RtcEngine {
  final calls = <Invocation>[];
  final failing = <Symbol>{};
  Completer<void>? holdInitialize;
  RtcEngineEventHandler? handler;

  List<String> get names => [for (final c in calls) c.memberName.toString().split('"')[1]];
  Invocation call(Symbol name) => calls.singleWhere((c) => c.memberName == name);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);
    if (invocation.memberName == #registerEventHandler) {
      handler = invocation.positionalArguments.single as RtcEngineEventHandler;
      return null;
    }
    if (failing.contains(invocation.memberName)) return Future<void>.error(StateError('refused'));
    if (invocation.memberName == #initialize && holdInitialize != null) return holdInitialize!.future;
    return Future<void>.value();
  }
}

// Above 2^31, where a signed 32-bit number would turn negative.
const otherUid = 4000000000;

final details = JoinDetails(
  appId: 'app',
  channel: 'channel',
  uid: 12,
  otherUid: otherUid,
  token: 'token',
  mediaKey: base64Encode(List.filled(32, 1)),
  mediaSalt: base64Encode(List.filled(32, 2)),
);

const connection = RtcConnection(channelId: 'channel');

void main() {
  late FakeRtc rtc;
  late AgoraVideoEngine engine;
  late List<VideoEvent> events;
  late List<bool> screen;

  setUp(() {
    rtc = FakeRtc();
    screen = [];
    engine = AgoraVideoEngine(
      create: () => rtc,
      askPermissions: () async => true,
      keepScreenOn: (on) async => screen.add(on),
    );
    events = [];
    engine.events.listen(events.add);
  });

  /// What each allowlist was last set to.
  List<Object?> allowed(Symbol list) =>
      [for (final c in rtc.calls) if (c.memberName == list) c.namedArguments[#uidList]];

  test('encrypts before joining, listens only to the other side and writes no SDK log', () async {
    await engine.join(details);

    final context = rtc.call(#initialize).positionalArguments.single as RtcEngineContext;
    expect(context.appId, 'app');
    expect(context.logConfig!.level, LogLevel.logLevelNone);

    expect(rtc.names.indexOf('enableEncryption'), lessThan(rtc.names.indexOf('joinChannel')));
    expect(rtc.call(#enableEncryption).namedArguments[#enabled], true);
    final encryption = rtc.call(#enableEncryption).namedArguments[#config] as EncryptionConfig;
    expect(encryption.encryptionMode, EncryptionMode.aes256Gcm2);
    expect(encryption.encryptionKey, details.mediaKey);
    expect(encryption.encryptionKdfSalt, List.filled(32, 2));

    for (final list in [#setSubscribeAudioAllowlist, #setSubscribeVideoAllowlist]) {
      expect(rtc.names.indexOf(list.toString().split('"')[1]), lessThan(rtc.names.indexOf('joinChannel')));
      expect(rtc.call(list).namedArguments[#uidList], [otherUid]);
    }
    final join = rtc.call(#joinChannel).namedArguments;
    expect((join[#token], join[#channelId], join[#uid]), ('token', 'channel', 12));
    expect(rtc.names.where((n) => n.toLowerCase().contains('record')), isEmpty);
  });

  test('does not join when encryption cannot be switched on', () async {
    rtc.failing.add(#enableEncryption);

    await expectLater(engine.join(details), throwsStateError);

    expect(rtc.names, isNot(contains('joinChannel')));
    expect(rtc.names, isNot(contains('startPreview')));
    expect(rtc.names.last, 'release');
  });

  test('leaving while a join is under way still releases the camera', () async {
    rtc.holdInitialize = Completer<void>();
    final joining = engine.join(details);
    final leaving = engine.leave();
    rtc.holdInitialize!.complete();
    await Future.wait([joining, leaving]);

    expect(rtc.names.sublist(rtc.names.indexOf('joinChannel') + 1), ['leaveChannel', 'stopPreview', 'release']);
  });

  test('releases everything once, even when a step fails', () async {
    await engine.join(details);
    rtc.failing.add(#leaveChannel);

    await engine.leave();
    await engine.leave();

    expect(rtc.names.where((n) => n == 'release'), hasLength(1));
    expect(rtc.names.where((n) => n == 'stopPreview'), hasLength(1));
  });

  test('reports the other side, and nobody else', () async {
    await engine.join(details);
    final h = rtc.handler!;

    h.onUserJoined!(connection, 99, 0);
    h.onUserOffline!(connection, 99, UserOfflineReasonType.userOfflineQuit);
    await pumpEventQueue();
    expect(events, isEmpty);

    h.onUserJoined!(connection, otherUid.toSigned(32), 0);
    h.onUserOffline!(connection, otherUid, UserOfflineReasonType.userOfflineQuit);
    await pumpEventQueue();
    expect(events, [VideoEvent.otherJoined, VideoEvent.otherLeft]);
  });

  test('follows the other side to a new number without joining again', () async {
    await engine.join(details);
    final h = rtc.handler!;
    // The new number joins before the app knows it is the one to show.
    h.onUserJoined!(connection, 99, 0);
    await pumpEventQueue();
    expect(events, isEmpty);

    await engine.watch(99);
    await pumpEventQueue();
    expect(events, [VideoEvent.otherJoined]);
    for (final list in [#setSubscribeAudioAllowlist, #setSubscribeVideoAllowlist]) {
      expect(allowed(list).last, [99]);
    }

    // The old number is nobody now.
    h.onUserOffline!(connection, otherUid, UserOfflineReasonType.userOfflineQuit);
    await pumpEventQueue();
    expect(events, [VideoEvent.otherJoined]);

    // A number that has not joined yet is not there until it does.
    await engine.watch(100);
    h.onUserJoined!(connection, 100, 0);
    await pumpEventQueue();
    expect(events, [VideoEvent.otherJoined, VideoEvent.otherLeft, VideoEvent.otherJoined]);
    expect(rtc.names.where((n) => n == 'joinChannel'), hasLength(1));
  });

  test('watching the same number, or watching outside a call, changes nothing', () async {
    await engine.watch(99);
    expect(rtc.calls, isEmpty);

    await engine.join(details);
    final before = rtc.calls.length;
    await engine.watch(otherUid.toSigned(32));
    await pumpEventQueue();
    expect(rtc.calls, hasLength(before));
    expect(events, isEmpty);
  });

  test('keeps the screen on from the join until the leave', () async {
    await engine.join(details);
    expect(screen, [true]);

    await engine.leave();
    expect(screen, [true, false]);
  });

  test('a screen that cannot be kept on never stops a call or its release', () async {
    final stubborn = AgoraVideoEngine(
      create: () => rtc,
      askPermissions: () async => true,
      keepScreenOn: (_) async => throw StateError('no such channel'),
    );

    await stubborn.join(details);
    await stubborn.leave();

    expect(rtc.names, containsAllInOrder(['joinChannel', 'leaveChannel', 'release']));
  });

  test('turns connection changes into what the screen understands', () async {
    await engine.join(details);
    final h = rtc.handler!;
    void state(ConnectionStateType s, ConnectionChangedReasonType r) => h.onConnectionStateChanged!(connection, s, r);

    state(ConnectionStateType.connectionStateConnected, ConnectionChangedReasonType.connectionChangedJoinSuccess);
    state(ConnectionStateType.connectionStateReconnecting, ConnectionChangedReasonType.connectionChangedInterrupted);
    state(ConnectionStateType.connectionStateConnected, ConnectionChangedReasonType.connectionChangedRejoinSuccess);
    h.onTokenPrivilegeWillExpire!(connection, 'token');
    state(ConnectionStateType.connectionStateFailed, ConnectionChangedReasonType.connectionChangedBannedByServer);
    state(ConnectionStateType.connectionStateFailed, ConnectionChangedReasonType.connectionChangedTokenExpired);
    h.onEncryptionError!(connection, EncryptionErrorType.encryptionErrorDecryptionFailure);
    await pumpEventQueue();

    expect(events, [
      VideoEvent.reconnecting,
      VideoEvent.reconnected,
      VideoEvent.tokenExpiring,
      VideoEvent.removed,
      VideoEvent.failed,
      VideoEvent.failed,
    ]);
  });

  test('turning the camera off stops the capture, and muting stops the sound', () async {
    await engine.join(details);
    rtc.calls.clear();

    await engine.setCamera(false);
    await engine.setMicrophone(false);

    expect(rtc.names, ['enableLocalVideo', 'stopPreview', 'muteLocalAudioStream']);
    expect(rtc.call(#enableLocalVideo).positionalArguments, [false]);
    expect(rtc.call(#muteLocalAudioStream).positionalArguments, [true]);
  });
}
