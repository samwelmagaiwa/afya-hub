import 'package:http/http.dart' as http;
import 'package:afya_hub/core/config/app_config.dart';
import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Future<ApiFailure> failureOf(Future<Object?> call) async {
  try {
    await call;
  } on ApiFailure catch (e) {
    return e;
  }
  fail('expected an ApiFailure');
}

void main() {
  group('requests', () {
    test('sends the bearer token and accepts JSON', () async {
      final backend = FakeBackend(checkContract: false)..json('GET /api/v1/ping', {'ok': true});
      final api = backend.apiClient();
      final result = await api.getObject('/api/v1/ping', (j) => j['ok']);
      expect(result, true);
      final request = backend.requests.single;
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(request.url.origin, 'https://api.test');
    });

    test('refuses a path outside /api/v1/', () async {
      final backend = FakeBackend(checkContract: false);
      final api = backend.apiClient();
      expect(() => api.getObject('/other', (j) => j), throwsArgumentError);
      expect(backend.requests, isEmpty);
    });

    test('sends the Idempotency-Key header when given, and not otherwise', () async {
      final backend = FakeBackend(checkContract: false)..json('POST /api/v1/things', {'id': '1'});
      final api = backend.apiClient();
      await api.postObject('/api/v1/things', (j) => j, body: {'a': 1}, idempotencyKey: 'abcdef12345');
      await api.postObject('/api/v1/things', (j) => j, body: {'a': 1});
      expect(backend.requests[0].headers['Idempotency-Key'], 'abcdef12345');
      expect(backend.requests[1].headers.containsKey('Idempotency-Key'), isFalse);
    });

    test('a public call carries no Authorization header', () async {
      final backend = FakeBackend(checkContract: false)..json('GET /api/v1/public/x', {'a': 1});
      await backend.apiClient().getPublicObject('/api/v1/public/x', (j) => j);
      expect(backend.requests.single.headers.containsKey('Authorization'), isFalse);
    });

    test('empty query values are left out', () async {
      final backend = FakeBackend(checkContract: false)..json('GET /api/v1/list', <Object>[]);
      await backend.apiClient().getList('/api/v1/list', (j) => j, query: {'a': null, 'b': '', 'c': 'x'});
      expect(backend.requests.single.url.queryParameters, {'c': 'x'});
    });
  });

  group('failures', () {
    final cases = <int, FailureKind>{
      400: FailureKind.invalid,
      401: FailureKind.unauthorized,
      403: FailureKind.forbidden,
      404: FailureKind.notFound,
      409: FailureKind.conflict,
      422: FailureKind.ruleViolation,
      429: FailureKind.rateLimited,
      500: FailureKind.server,
      503: FailureKind.server,
    };
    cases.forEach((status, kind) {
      test('$status becomes $kind and carries no server text', () async {
        final backend = FakeBackend(checkContract: false)..on('GET /api/v1/x', (_) => problem(status));
        final failure = await failureOf(backend.apiClient(tokens: FakeTokens(refreshed: 'again')).getObject('/api/v1/x', (j) => j));
        expect(failure.kind, kind);
        expect(failure.toString(), isNot(contains('SECRET')));
      });
    });

    test('429 keeps Retry-After, clamped to a sane range', () async {
      final backend = FakeBackend(checkContract: false)
        ..on('GET /api/v1/a', (_) => problem(429, headers: {'retry-after': '30'}))
        ..on('GET /api/v1/b', (_) => problem(429, headers: {'retry-after': '999999'}))
        ..on('GET /api/v1/c', (_) => problem(429));
      final api = backend.apiClient();
      expect((await failureOf(api.getObject('/api/v1/a', (j) => j))).retryAfter, const Duration(seconds: 30));
      expect((await failureOf(api.getObject('/api/v1/b', (j) => j))).retryAfter, const Duration(seconds: 3600));
      expect((await failureOf(api.getObject('/api/v1/c', (j) => j))).retryAfter, isNull);
    });

    test('a 400 keeps the names of the invalid fields, not their values', () async {
      final backend = FakeBackend(checkContract: false)
        ..on('POST /api/v1/x', (_) => jsonResponse({'status': 400, 'fields': ['legalName'], 'detail': 'bad Jane Doe'}, status: 400));
      final failure = await failureOf(backend.apiClient().postObject('/api/v1/x', (j) => j, body: {}));
      expect(failure.fields, ['legalName']);
      expect(failure.toString(), isNot(contains('Jane')));
    });

    test('a body that is not JSON is an unexpected response', () async {
      final backend = FakeBackend(checkContract: false)..on('GET /api/v1/x', (_) => http.Response('<html>', 200));
      final failure = await failureOf(backend.apiClient().getObject('/api/v1/x', (j) => j));
      expect(failure.kind, FailureKind.unexpectedResponse);
    });

    test('a body of the wrong shape is an unexpected response', () async {
      final backend = FakeBackend(checkContract: false)..json('GET /api/v1/x', {'id': 5});
      final failure = await failureOf(backend.apiClient().getObject('/api/v1/x', (j) => j['id'] as String));
      expect(failure.kind, FailureKind.unexpectedResponse);
    });

    test('an unconfigured build makes no request', () async {
      final backend = FakeBackend(checkContract: false);
      final api = backend.apiClient(config: const AppConfig(apiBaseUrl: '', issuer: '', clientId: 'x', redirectUrl: 'a:/b', privacyNoticeVersion: ''));
      expect((await failureOf(api.getObject('/api/v1/x', (j) => j))).kind, FailureKind.notConfigured);
      expect(backend.requests, isEmpty);
    });

    test('plain http is refused in a build that does not allow it', () {
      const config = AppConfig(apiBaseUrl: 'http://api.test', issuer: 'https://id.test/realms/afya', clientId: 'x', redirectUrl: 'a:/b', privacyNoticeVersion: '1');
      expect(config.isConfigured, isFalse);
    });
  });

  group('expired token', () {
    test('one refresh and one retry, then the call succeeds', () async {
      var calls = 0;
      final backend = FakeBackend(checkContract: false)..on('GET /api/v1/x', (r) => ++calls == 1 ? problem(401) : jsonResponse({'ok': true}));
      final tokens = FakeTokens(token: 'old', refreshed: 'new');
      final result = await backend.apiClient(tokens: tokens).getObject('/api/v1/x', (j) => j['ok']);
      expect(result, true);
      expect(tokens.refreshCalls, 1);
      expect(backend.requests.last.headers['Authorization'], 'Bearer new');
      expect(tokens.expiredCalls, 0);
    });

    test('a second 401 ends the session instead of looping', () async {
      final backend = FakeBackend(checkContract: false)..on('GET /api/v1/x', (_) => problem(401));
      final tokens = FakeTokens(token: 'old', refreshed: 'newer');
      final failure = await failureOf(backend.apiClient(tokens: tokens).getObject('/api/v1/x', (j) => j));
      expect(failure.kind, FailureKind.unauthorized);
      expect(backend.requests, hasLength(2));
      expect(tokens.expiredCalls, 1);
    });

    test('the same Idempotency-Key is used on the retry', () async {
      var calls = 0;
      final backend = FakeBackend(checkContract: false)..on('POST /api/v1/x', (r) => ++calls == 1 ? problem(401) : jsonResponse({'id': '1'}));
      await backend.apiClient(tokens: FakeTokens(refreshed: 'new')).postObject('/api/v1/x', (j) => j, body: {}, idempotencyKey: 'key-12345678');
      expect(backend.requests.map((r) => r.headers['Idempotency-Key']), ['key-12345678', 'key-12345678']);
    });
  });
}
