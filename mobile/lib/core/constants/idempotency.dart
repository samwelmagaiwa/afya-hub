import 'dart:math';

final _random = Random.secure();

/// A new `Idempotency-Key`: 32 hex characters, which matches the API's `^[A-Za-z0-9_-]{8,64}$`.
///
/// One key stands for one intent of the person ("book this slot"). Keep it while the same request is retried
/// after a failure, so the server returns the first result instead of creating a second one; make a new one
/// when the request changes.
String newIdempotencyKey() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Holds one key per distinct request. Call [forRequest] with a fingerprint of what is being sent: the same
/// fingerprint gives the same key (a retry), another fingerprint gives a new key. Call [reset] after success.
class IdempotencyKeys {
  String? _fingerprint;
  String? _key;

  String forRequest(String fingerprint) {
    if (_fingerprint != fingerprint || _key == null) {
      _fingerprint = fingerprint;
      _key = newIdempotencyKey();
    }
    return _key!;
  }

  void reset() {
    _fingerprint = null;
    _key = null;
  }
}
