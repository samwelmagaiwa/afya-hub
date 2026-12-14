import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The tokens of one session. Held in memory and in secure storage only.
@immutable
class AuthTokens {
  const AuthTokens({required this.accessToken, this.refreshToken, this.idToken, this.expiresAt});

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
  final DateTime? expiresAt;

  // A token must never reach a log or an error report by accident.
  @override
  String toString() => 'AuthTokens(<redacted>)';
}

/// Where tokens live between launches. Only platform secure storage (Android Keystore, iOS Keychain) qualifies.
abstract class TokenStore {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  final FlutterSecureStorage _storage;

  static const _access = 'afya.access_token';
  static const _refresh = 'afya.refresh_token';
  static const _id = 'afya.id_token';
  static const _expires = 'afya.expires_at';

  @override
  Future<AuthTokens?> read() async {
    final access = await _storage.read(key: _access);
    if (access == null || access.isEmpty) return null;
    final expires = int.tryParse(await _storage.read(key: _expires) ?? '');
    return AuthTokens(
      accessToken: access,
      refreshToken: await _storage.read(key: _refresh),
      idToken: await _storage.read(key: _id),
      expiresAt: expires == null ? null : DateTime.fromMillisecondsSinceEpoch(expires, isUtc: true),
    );
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    await _storage.write(key: _access, value: tokens.accessToken);
    await _write(_refresh, tokens.refreshToken);
    await _write(_id, tokens.idToken);
    await _write(_expires, tokens.expiresAt?.toUtc().millisecondsSinceEpoch.toString());
  }

  Future<void> _write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);

  @override
  Future<void> clear() async {
    for (final key in const [_access, _refresh, _id, _expires]) {
      await _storage.delete(key: key);
    }
  }
}
