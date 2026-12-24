import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:afya_hub/core/config/app_config.dart';
import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/core/security/app_auth_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/fake_backend.dart';

void main() {
  final now = DateTime.utc(2026, 12, 23, 10);
  const challenge = 'a1b2c3d4-0000-4000-8000-000000000001';

  AppAuthGateway gateway(Future<http.Response> Function(http.Request) handler, {AppConfig config = testConfig}) =>
      AppAuthGateway(config, null, MockClient(handler), () => now, const Duration(milliseconds: 200));

  http.Response tokens() => jsonResponse({
    'access_token': 'acc',
    'refresh_token': 'ref',
    'id_token': 'idt',
    'expires_in': 300,
    'token_type': 'Bearer',
  });

  Future<ApiFailure> failure(Future<Object?> call) async {
    try {
      await call;
    } on ApiFailure catch (e) {
      return e;
    }
    fail('expected an ApiFailure');
  }

  test('posts a form to the realm token endpoint with the code, and no password', () async {
    late http.Request seen;
    final result = await gateway((r) async {
      seen = r;
      return tokens();
    }).signInWithCode(challengeId: challenge, code: '123456');
    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://id.test/realms/afya/protocol/openid-connect/token');
    expect(seen.headers['content-type'], startsWith('application/x-www-form-urlencoded'));
    expect(Uri.splitQueryString(seen.body), {
      'client_id': 'afya-mobile',
      'grant_type': 'password',
      'scope': 'openid',
      'otp_challenge': challenge,
      'otp_code': '123456',
    });
    // The code is in the body, never in the address.
    expect(seen.url.toString(), isNot(contains('123456')));
    expect(seen.url.query, isEmpty);
    expect(seen.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
    expect(result.accessToken, 'acc');
    expect(result.refreshToken, 'ref');
    expect(result.idToken, 'idt');
    expect(result.expiresAt, now.add(const Duration(seconds: 300)));
  });

  test('a trailing slash on the issuer does not double up', () async {
    late Uri url;
    const config = AppConfig(
      apiBaseUrl: 'https://api.test',
      issuer: 'https://id.test/realms/afya/',
      clientId: 'afya-mobile',
      redirectUrl: 'x:/y',
      privacyNoticeVersion: '1',
    );
    await gateway((r) async {
      url = r.url;
      return tokens();
    }, config: config).signInWithCode(challengeId: challenge, code: '123456');
    expect(url.path, '/realms/afya/protocol/openid-connect/token');
  });

  test('a wrong, expired or used code (401) is one failure: unauthorized', () async {
    final e = await failure(
      gateway((r) async => jsonResponse({'error': 'invalid_grant', 'error_description': 'SECRET'}, status: 401))
          .signInWithCode(challengeId: challenge, code: '000000'),
    );
    expect(e.kind, FailureKind.unauthorized);
    expect(e.toString(), isNot(contains('SECRET')));
  });

  test('invalid_grant sent as 400 is the same failure', () async {
    final e = await failure(
      gateway((r) async => jsonResponse({'error': 'invalid_grant'}, status: 400)).signInWithCode(challengeId: challenge, code: '000000'),
    );
    expect(e.kind, FailureKind.unauthorized);
  });

  test('another 400 is invalid, 429 keeps the wait, 5xx is a server failure', () async {
    expect(
      (await failure(gateway((r) async => jsonResponse({'error': 'invalid_request'}, status: 400)).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.invalid,
    );
    final limited = await failure(
      gateway((r) async => jsonResponse({}, status: 429, headers: {'retry-after': '42'})).signInWithCode(challengeId: challenge, code: '123456'),
    );
    expect(limited.kind, FailureKind.rateLimited);
    expect(limited.retryAfter, const Duration(seconds: 42));
    expect((await failure(gateway((r) async => problem(503)).signInWithCode(challengeId: challenge, code: '123456'))).kind, FailureKind.server);
  });

  test('offline, a failed handshake and a slow answer are network and timeout failures', () async {
    expect(
      (await failure(gateway((r) async => throw const SocketException('x')).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.network,
    );
    expect(
      (await failure(gateway((r) async => throw http.ClientException('x')).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.network,
    );
    expect(
      (await failure(gateway((r) async => throw const HandshakeException('x')).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.network,
    );
    expect(
      (await failure(gateway((r) => Completer<http.Response>().future).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.timeout,
    );
  });

  test('a 200 without an access token, or with a body that is not an object, is an unexpected response', () async {
    for (final body in [<String, Object?>{'refresh_token': 'r'}, <String, Object?>{'access_token': ''}]) {
      expect(
        (await failure(gateway((r) async => jsonResponse(body)).signInWithCode(challengeId: challenge, code: '123456'))).kind,
        FailureKind.unexpectedResponse,
      );
    }
    expect(
      (await failure(gateway((r) async => http.Response('[]', 200)).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.unexpectedResponse,
    );
    expect(
      (await failure(gateway((r) async => http.Response('<html>', 200)).signInWithCode(challengeId: challenge, code: '123456'))).kind,
      FailureKind.unexpectedResponse,
    );
  });

  test('a request of the wrong shape never leaves the device', () async {
    var calls = 0;
    final g = gateway((r) async {
      calls++;
      return tokens();
    });
    for (final code in ['', '12345', '1234567', 'abcdef', '12 456', '１２３４５６', '123456\n']) {
      expect((await failure(g.signInWithCode(challengeId: challenge, code: code))).kind, FailureKind.invalid, reason: code);
    }
    for (final id in ['', 'short', 'x' * 65, 'has space in it!', 'a&grant_type=password']) {
      expect((await failure(g.signInWithCode(challengeId: id, code: '123456'))).kind, FailureKind.invalid, reason: id);
    }
    expect(calls, 0);
  });

  test('without a configured identity provider nothing is sent', () async {
    var calls = 0;
    const empty = AppConfig(apiBaseUrl: '', issuer: '', clientId: 'afya-mobile', redirectUrl: 'x:/y', privacyNoticeVersion: '1');
    final e = await failure(
      gateway((r) async {
        calls++;
        return tokens();
      }, config: empty).signInWithCode(challengeId: challenge, code: '123456'),
    );
    expect(e.kind, FailureKind.notConfigured);
    expect(calls, 0);
  });

  test('a plain-http issuer is refused in a build that does not allow it', () async {
    var calls = 0;
    const plain = AppConfig(
      apiBaseUrl: 'http://api.test',
      issuer: 'http://id.test/realms/afya',
      clientId: 'afya-mobile',
      redirectUrl: 'x:/y',
      privacyNoticeVersion: '1',
    );
    final e = await failure(
      gateway((r) async {
        calls++;
        return tokens();
      }, config: plain).signInWithCode(challengeId: challenge, code: '123456'),
    );
    expect(e.kind, FailureKind.notConfigured);
    expect(calls, 0);
  });

  test('what the failure says never contains the code or the challenge', () async {
    final e = await failure(
      gateway((r) async => jsonResponse({'error': 'invalid_grant'}, status: 401)).signInWithCode(challengeId: challenge, code: '654321'),
    );
    expect('$e', isNot(contains('654321')));
    expect('$e', isNot(contains(challenge)));
    expect(utf8.encode('$e'), isNotEmpty);
  });
}
