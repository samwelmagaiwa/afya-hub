// Starts the app against [MockBackend]: no server, no Keycloak, no location permission. Used by `lib/main.dart` when
// `--dart-define=USE_MOCK_DATA=true` is given in a non-release build, and by `tool/ui_preview/main.dart`.
//
//     flutter run --dart-define=USE_MOCK_DATA=true
//     flutter run --dart-define=USE_MOCK_DATA=true --dart-define=MOCK_ROLE=professional
//     flutter run --dart-define=USE_MOCK_DATA=true --dart-define=MOCK_SIGNED_OUT=true   (start at the welcome screen)
//
// The sign-in button signs in as the invented account at once. The fake tokens below mean nothing to any server and are
// never written to secure storage.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';

import '../app/afya_root.dart';
import '../app/providers.dart';
import '../core/config/app_config.dart';
import '../core/errors/api_failure.dart';
import '../core/network/api_client.dart';
import '../core/security/session.dart';
import '../core/storage/token_store.dart';
import '../features/patient/provider_discovery/data/discovery_repository.dart';
import '../features/patient/provider_discovery/data/location_service.dart';
import 'mock_backend.dart';

const _config = AppConfig(
  apiBaseUrl: 'https://api.mock.invalid',
  issuer: 'https://id.mock.invalid/realms/afya',
  clientId: 'afya-mobile',
  redirectUrl: 'tz.healthcare.afyahub:/oauth2redirect',
  privacyNoticeVersion: '2026-1',
);

const _fakeTokens = AuthTokens(accessToken: 'mock-access-token');

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> accessToken({bool forceRefresh = false}) async => _fakeTokens.accessToken;

  @override
  Future<void> sessionExpired() async {}
}

/// Keeps the "signed in" state in memory only.
class _MemoryStore implements TokenStore {
  _MemoryStore({required bool signedIn}) : _tokens = signedIn ? _fakeTokens : null;

  AuthTokens? _tokens;

  @override
  Future<AuthTokens?> read() async => _tokens;

  @override
  Future<void> write(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}

class _Gateway implements AuthGateway {
  @override
  Future<AuthTokens> signIn() async => _fakeTokens;

  /// In the mock the only code that works is 123456, so the screens can be seen and the wrong-code path tried.
  @override
  Future<AuthTokens> signInWithCode({required String challengeId, required String code}) async {
    if (code != '123456') throw const ApiFailure(FailureKind.unauthorized, status: 401);
    return _fakeTokens;
  }

  @override
  Future<AuthTokens?> refresh(String refreshToken) async => _fakeTokens;

  @override
  Future<void> endSession(String? idToken) async {}
}

/// A fixed place in Dar es Salaam, so Find care works without asking for the location permission.
class _Place implements LocationService {
  @override
  Future<LocationResult> currentPlace() async =>
      const LocationResult(LocationOutcome.ok, SearchPlace(-6.7924, 39.2083));
}

Future<void> runMockApp({bool signedOut = false, MockRole role = MockRole.patient}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final backend = MockBackend(role: role);
  final overrides = <Override>[
    appConfigProvider.overrideWithValue(_config),
    sessionManagerProvider.overrideWithValue(
      SessionManager(
        gateway: _Gateway(),
        store: _MemoryStore(signedIn: !signedOut),
      ),
    ),
    apiClientProvider.overrideWithValue(ApiClient(config: _config, httpClient: backend.client, tokens: _Tokens())),
    locationServiceProvider.overrideWithValue(_Place()),
  ];
  runApp(ProviderScope(retry: (count, error) => null, overrides: overrides, child: const AfyaRoot()));
}
