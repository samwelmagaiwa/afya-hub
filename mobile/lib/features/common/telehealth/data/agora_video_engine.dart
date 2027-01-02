import 'dart:async';
import 'dart:convert';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import 'telehealth_repository.dart';
import 'video_engine.dart';

/// [VideoEngine] on Agora's SDK (ADR-007). Media is encrypted with the key of this visit, nothing is recorded, only the
/// other side of the appointment is heard or shown, and the SDK is told to write no log. The screen stays on while in
/// a call.
class AgoraVideoEngine implements VideoEngine {
  AgoraVideoEngine({
    RtcEngine Function()? create,
    Future<bool> Function()? askPermissions,
    Future<void> Function(bool on)? keepScreenOn,
  }) : _create = create ?? createAgoraRtcEngine,
       _askPermissions = askPermissions ?? _askDevice,
       _keepScreenOn = keepScreenOn ?? _keepDeviceScreenOn;

  final RtcEngine Function() _create;
  final Future<bool> Function() _askPermissions;
  final Future<void> Function(bool on) _keepScreenOn;
  final _events = StreamController<VideoEvent>.broadcast();

  /// Handled by the app's own Android and iOS code (MainActivity.kt, AppDelegate.swift).
  static const _screen = MethodChannel('tz.healthcare.afya_hub/screen');

  /// Joins and leaves run one after another, so that leaving while a join is under way still releases the camera.
  Future<void> _queue = Future.value();
  RtcEngine? _engine;
  VideoViewController? _local;
  VideoViewController? _remote;
  String? _channel;

  /// The participant number heard and shown, and who is in the channel at all, all as unsigned 32-bit numbers.
  int? _other;
  Set<int> _present = {};

  static Future<bool> _askDevice() async {
    final answers = await [Permission.camera, Permission.microphone].request();
    return answers.values.every((status) => status.isGranted);
  }

  static Future<void> _keepDeviceScreenOn(bool on) => _screen.invokeMethod<void>('keepOn', on);

  /// Participant numbers are unsigned 32-bit; compare them as such however the platform hands them over.
  static int _number(int uid) => uid & 0xFFFFFFFF;

  @override
  bool get available => true;

  @override
  Future<bool> requestPermissions() => _askPermissions();

  @override
  Stream<VideoEvent> get events => _events.stream;

  @override
  Future<void> join(JoinDetails details) => _inTurn(() async {
    await _release();
    final engine = _create();
    _engine = engine;
    try {
      await engine.initialize(
        RtcEngineContext(
          appId: details.appId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          // The SDK's log file would hold the channel name and more.
          logConfig: const LogConfig(level: LogLevel.logLevelNone),
        ),
      );
      _channel = details.channel;
      _other = _number(details.otherUid);
      _present = {};
      engine.registerEventHandler(_handler(_present));
      // Before joining. If it cannot be switched on this throws, and nothing is ever sent unencrypted.
      await engine.enableEncryption(
        enabled: true,
        config: EncryptionConfig(
          encryptionMode: EncryptionMode.aes256Gcm2,
          encryptionKey: details.mediaKey,
          encryptionKdfSalt: base64Decode(details.mediaSalt),
        ),
      );
      await _subscribeOnlyTo(engine, details.otherUid);
      await engine.enableVideo();
      await engine.startPreview();
      await engine.joinChannel(
        token: details.token,
        channelId: details.channel,
        uid: details.uid,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
      _local = VideoViewController(rtcEngine: engine, canvas: const VideoCanvas(uid: 0));
      _remote = _viewOf(engine, details.otherUid, details.channel);
      await _holdScreen(true);
    } catch (_) {
      await _release();
      rethrow;
    }
  });

  @override
  Future<void> watch(int otherUid) => _inTurn(() async {
    final engine = _engine;
    final channel = _channel;
    if (engine == null || channel == null || _number(otherUid) == _other) return;
    await _subscribeOnlyTo(engine, otherUid);
    _other = _number(otherUid);
    _remote = _viewOf(engine, otherUid, channel);
    // It may have joined before it was asked for, or not be there yet.
    _events.add(_present.contains(_other) ? VideoEvent.otherJoined : VideoEvent.otherLeft);
  });

  static Future<void> _subscribeOnlyTo(RtcEngine engine, int uid) async {
    await engine.setSubscribeAudioAllowlist(uidList: [uid], uidNumber: 1);
    await engine.setSubscribeVideoAllowlist(uidList: [uid], uidNumber: 1);
  }

  static VideoViewController _viewOf(RtcEngine engine, int uid, String channel) => VideoViewController.remote(
    rtcEngine: engine,
    canvas: VideoCanvas(uid: uid),
    connection: RtcConnection(channelId: channel),
  );

  RtcEngineEventHandler _handler(Set<int> present) {
    var reconnecting = false;
    return RtcEngineEventHandler(
      onUserJoined: (_, uid, _) {
        present.add(_number(uid));
        if (_number(uid) == _other) _events.add(VideoEvent.otherJoined);
      },
      onUserOffline: (_, uid, _) {
        present.remove(_number(uid));
        if (_number(uid) == _other) _events.add(VideoEvent.otherLeft);
      },
      onTokenPrivilegeWillExpire: (_, _) => _events.add(VideoEvent.tokenExpiring),
      onConnectionStateChanged: (_, state, reason) {
        if (reason == ConnectionChangedReasonType.connectionChangedBannedByServer) {
          _events.add(VideoEvent.removed);
        } else if (state == ConnectionStateType.connectionStateFailed ||
            reason == ConnectionChangedReasonType.connectionChangedTokenExpired) {
          _events.add(VideoEvent.failed);
        } else if (state == ConnectionStateType.connectionStateReconnecting) {
          reconnecting = true;
          _events.add(VideoEvent.reconnecting);
        } else if (state == ConnectionStateType.connectionStateConnected && reconnecting) {
          reconnecting = false;
          _events.add(VideoEvent.reconnected);
        }
      },
      // The other side's media cannot be read: end the call rather than show a black screen.
      onEncryptionError: (_, _) => _events.add(VideoEvent.failed),
    );
  }

  @override
  Future<void> renew(String token) async => _engine?.renewToken(token);

  @override
  Future<void> setMicrophone(bool on) async => _engine?.muteLocalAudioStream(!on);

  /// Off stops the capture itself, not only the sending, so the camera indicator goes out.
  @override
  Future<void> setCamera(bool on) async {
    final engine = _engine;
    if (engine == null) return;
    await engine.enableLocalVideo(on);
    if (on) {
      await engine.updateChannelMediaOptions(const ChannelMediaOptions(publishCameraTrack: true));
      await engine.startPreview();
    } else {
      await engine.stopPreview();
    }
  }

  @override
  Widget remoteView() {
    final controller = _remote;
    // A new view for a new number, rather than the old one told to show someone else.
    return controller == null ? const SizedBox.shrink() : AgoraVideoView(key: ValueKey(_other), controller: controller);
  }

  @override
  Widget localView() {
    final controller = _local;
    return controller == null ? const SizedBox.shrink() : AgoraVideoView(controller: controller);
  }

  @override
  Future<void> leave() => _inTurn(_release);

  Future<void> _inTurn(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    // A failed join must not block the leave that follows it.
    _queue = next.then((_) {}, onError: (_) {});
    return next;
  }

  /// The screen must not lock in the middle of a consultation. Never a reason to fail or to leave a call.
  Future<void> _holdScreen(bool on) async {
    try {
      await _keepScreenOn(on);
    } catch (e) {
      debugPrint('keeping the screen on failed: ${e.runtimeType}');
    }
  }

  Future<void> _release() async {
    final engine = _engine;
    _engine = null;
    _local = null;
    _remote = null;
    _channel = null;
    _other = null;
    if (engine == null) return;
    await _holdScreen(false);
    // Each on its own, so that one failing does not leave the camera or microphone on.
    for (final step in [() => engine.leaveChannel(), () => engine.stopPreview(), () => engine.release()]) {
      try {
        await step();
      } catch (e) {
        debugPrint('video release step failed: ${e.runtimeType}');
      }
    }
  }
}
