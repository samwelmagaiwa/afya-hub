import 'package:flutter/widgets.dart';

import 'telehealth_repository.dart';

/// What the video connection tells the screen.
enum VideoEvent { otherJoined, otherLeft, reconnecting, reconnected, tokenExpiring, removed, failed }

/// The video SDK behind a small interface (HCP-ARCH-003 section 25), so screens and tests never depend on a vendor.
/// An implementation must encrypt the media with the key and salt given, record nothing, show only `otherUid`, and
/// log no token or key.
abstract class VideoEngine {
  /// False when this build cannot make video calls.
  bool get available;

  /// Camera and microphone. False if the person refused either.
  Future<bool> requestPermissions();

  Stream<VideoEvent> get events;

  Future<void> join(JoinDetails details);

  /// Replaces a token that is about to expire.
  Future<void> renew(String token);

  /// The other side's participant number changed (a patient sent out and let back in gets a new one): hear and show
  /// that number from now on, without leaving the call. Does nothing outside a call or if it is the same number.
  Future<void> watch(int otherUid);

  Future<void> setMicrophone(bool on);

  Future<void> setCamera(bool on);

  Widget remoteView();

  Widget localView();

  /// Leaves the call and releases the camera and microphone. Safe to call more than once.
  Future<void> leave();
}

/// The engine of a build that has no video SDK: it says so and does nothing.
class UnavailableVideoEngine implements VideoEngine {
  const UnavailableVideoEngine();

  @override
  bool get available => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Stream<VideoEvent> get events => const Stream.empty();

  @override
  Future<void> join(JoinDetails details) async => throw StateError('video is not available in this build');

  @override
  Future<void> renew(String token) async {}

  @override
  Future<void> watch(int otherUid) async {}

  @override
  Future<void> setMicrophone(bool on) async {}

  @override
  Future<void> setCamera(bool on) async {}

  @override
  Widget remoteView() => const SizedBox.shrink();

  @override
  Widget localView() => const SizedBox.shrink();

  @override
  Future<void> leave() async {}
}
