import 'dart:math';

import 'package:afya_hub/core/storage/device_id_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _BrokenStorage extends FlutterSecureStorage {
  const _BrokenStorage();

  @override
  Future<String?> read({required String key, AppleOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, AppleOptions? mOptions, WindowsOptions? wOptions}) =>
      throw StateError('keystore unavailable');

  @override
  Future<void> write({required String key, required String? value, AppleOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, AppleOptions? mOptions, WindowsOptions? wOptions}) =>
      throw StateError('keystore unavailable');
}

void main() {
  final shape = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

  test('makes a random id of the shape the API wants and keeps it', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = await SecureDeviceIdStore().read();
    expect(first, matches(shape));
    // A second store on the same storage (a new launch) finds the same id.
    expect(await SecureDeviceIdStore().read(), first);
  });

  test('two installs get different ids', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final a = await SecureDeviceIdStore(null, Random(1)).read();
    FlutterSecureStorage.setMockInitialValues({});
    final b = await SecureDeviceIdStore(null, Random(2)).read();
    expect(a, isNot(b));
  });

  test('a stored value of the wrong shape is replaced', () async {
    FlutterSecureStorage.setMockInitialValues({'afya.device_id': 'short; DROP'});
    final id = await SecureDeviceIdStore().read();
    expect(id, matches(shape));
    expect(id, isNot('short; DROP'));
  });

  test('storage that fails still gives a valid id for this run, the same each time', () async {
    final store = SecureDeviceIdStore(const _BrokenStorage());
    final id = await store.read();
    expect(id, matches(shape));
    expect(await store.read(), id);
  });
}
