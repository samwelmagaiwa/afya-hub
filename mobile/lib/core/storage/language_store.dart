import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers the language the person chose ('sw' or 'en') between launches. A language code is not sensitive, but
/// platform secure storage is already a dependency and is the only place this app keeps anything on the device
/// (no clinical content and no tokens are mixed in: one key, one short value).
abstract class LanguageStore {
  Future<String?> read();
  Future<void> write(String code);
}

class SecureLanguageStore implements LanguageStore {
  SecureLanguageStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _key = 'afya.language';

  /// Only the two supported codes are ever returned, whatever is on disk.
  @override
  Future<String?> read() async {
    final value = await _storage.read(key: _key);
    return value == 'sw' || value == 'en' ? value : null;
  }

  @override
  Future<void> write(String code) async {
    if (code != 'sw' && code != 'en') return;
    await _storage.write(key: _key, value: code);
  }
}
