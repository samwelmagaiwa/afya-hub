import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A random id made once per install. The server uses it only as a rate-limit key for sign-in codes; it proves nothing
/// about the device and is never built from a hardware or advertising id.
abstract class DeviceIdStore {
  Future<String> read();
}

class SecureDeviceIdStore implements DeviceIdStore {
  SecureDeviceIdStore([FlutterSecureStorage? storage, Random? random])
    : _storage = storage ?? const FlutterSecureStorage(),
      _random = random ?? Random.secure();

  final FlutterSecureStorage _storage;
  final Random _random;

  static const _key = 'afya.device_id';
  static final _valid = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

  String? _cached;

  @override
  Future<String> read() async {
    final cached = _cached;
    if (cached != null) return cached;
    try {
      final stored = await _storage.read(key: _key);
      if (stored != null && _valid.hasMatch(stored)) return _cached = stored;
    } on Object {
      // Storage that cannot be read: fall through to a fresh id.
    }
    final fresh = _generate();
    try {
      await _storage.write(key: _key, value: fresh);
    } on Object {
      // Storage that cannot be written: the id lives for this run only. Still a valid key for the limits.
    }
    return _cached = fresh;
  }

  /// 24 random bytes as base64url, 32 characters of `A-Za-z0-9_-`.
  String _generate() => base64UrlEncode(List<int>.generate(24, (_) => _random.nextInt(256)));
}
