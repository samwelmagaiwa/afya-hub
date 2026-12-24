import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/core/security/phone_number.dart';
import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_session.dart';

void main() {
  late MemoryStore store;
  late FakeGateway gateway;
  var clock = DateTime.utc(2026, 12, 1, 10);
  final phone = PhoneNumber.parse('0712000111').number!;

  SessionManager make() => SessionManager(gateway: gateway, store: store, now: () => clock);

  setUp(() {
    store = MemoryStore();
    gateway = FakeGateway();
    clock = DateTime.utc(2026, 12, 1, 10);
  });

  test('starts restoring, then signed out when nothing is stored', () async {
    final session = make();
    expect(session.status.value, SessionStatus.restoring);
    await session.restore();
    expect(session.status.value, SessionStatus.signedOut);
  });

  test('restores a stored session', () async {
    store.stored = const AuthTokens(accessToken: 'stored');
    final session = make();
    await session.restore();
    expect(session.status.value, SessionStatus.signedIn);
    expect(await session.accessToken(), 'stored');
  });

  test('sign-in keeps the tokens in secure storage and in memory', () async {
    final session = make();
    await session.signIn();
    expect(session.status.value, SessionStatus.signedIn);
    expect(store.stored?.accessToken, 'a1');
  });

  test('a token near its expiry is refreshed before use', () async {
    gateway.signInResult = AuthTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: clock.add(const Duration(seconds: 30)));
    final session = make();
    await session.signIn();
    expect(await session.accessToken(), 'a2');
    expect(gateway.refreshCalls, 1);
    expect(store.stored?.accessToken, 'a2');
  });

  test('a token far from expiry is used as it is', () async {
    gateway.signInResult = AuthTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: clock.add(const Duration(minutes: 10)));
    final session = make();
    await session.signIn();
    expect(await session.accessToken(), 'a1');
    expect(gateway.refreshCalls, 0);
  });

  test('simultaneous callers share one refresh', () async {
    final session = make();
    await session.signIn();
    final tokens = await Future.wait([
      session.accessToken(forceRefresh: true),
      session.accessToken(forceRefresh: true),
      session.accessToken(forceRefresh: true),
    ]);
    expect(tokens, everyElement('a2'));
    expect(gateway.refreshCalls, 1);
  });

  test('a refused refresh ends the session and clears storage', () async {
    gateway.refreshResult = null;
    final session = make();
    await session.signIn();
    expect(await session.accessToken(forceRefresh: true), isNull);
    expect(session.status.value, SessionStatus.signedOut);
    expect(store.stored, isNull);
  });

  test('a network failure while refreshing keeps the session', () async {
    gateway.refreshError = const ApiFailure(FailureKind.network);
    final session = make();
    await session.signIn();
    await expectLater(session.accessToken(forceRefresh: true), throwsA(isA<ApiFailure>()));
    expect(session.status.value, SessionStatus.signedIn);
    expect(store.stored, isNotNull);
  });

  test('sign-out clears local tokens even when the provider cannot be reached', () async {
    gateway.signInResult = const AuthTokens(accessToken: 'a1', idToken: 'id1');
    gateway.endSessionFails = true;
    final session = make();
    await session.signIn();
    await session.signOut();
    expect(session.status.value, SessionStatus.signedOut);
    expect(store.stored, isNull);
    expect(gateway.endedWith, 'id1');
    expect(await session.accessToken(), isNull);
  });

  test('tokens never appear in a string form', () {
    const tokens = AuthTokens(accessToken: 'secret-access', refreshToken: 'secret-refresh');
    expect(tokens.toString(), isNot(contains('secret')));
  });

  group('phone sign-in', () {
    test('keeps the tokens exactly as the browser sign-in does', () async {
      gateway.codeResult = AuthTokens(accessToken: 'c1', refreshToken: 'cr1', idToken: 'ci1', expiresAt: clock.add(const Duration(minutes: 5)));
      final session = make();
      await session.signInWithCode(challengeId: 'chal-0001', code: '123456', phone: phone);
      expect(session.status.value, SessionStatus.signedIn);
      expect(store.stored?.accessToken, 'c1');
      expect(store.stored?.refreshToken, 'cr1');
      expect(store.stored?.idToken, 'ci1');
      expect(await session.accessToken(), 'c1');
      expect(gateway.codes.single.challengeId, 'chal-0001');
    });

    test('a refused code leaves the session signed out and stores nothing', () async {
      gateway.codeError = const ApiFailure(FailureKind.unauthorized, status: 401);
      final session = make();
      await session.restore();
      await expectLater(
        session.signInWithCode(challengeId: 'chal-0001', code: '000000', phone: phone),
        throwsA(isA<ApiFailure>().having((e) => e.kind, 'kind', FailureKind.unauthorized)),
      );
      expect(session.status.value, SessionStatus.signedOut);
      expect(store.stored, isNull);
    });

    test('a session started by code is refreshed and ended like any other', () async {
      gateway.codeResult = AuthTokens(accessToken: 'c1', refreshToken: 'cr1', idToken: 'ci1', expiresAt: clock.add(const Duration(seconds: 20)));
      final session = make();
      await session.signInWithCode(challengeId: 'chal-0001', code: '123456', phone: phone);
      expect(await session.accessToken(), 'a2');
      expect(gateway.refreshCalls, 1);
      await session.signOut();
      expect(session.status.value, SessionStatus.signedOut);
      expect(store.stored, isNull);
    });
  });

  group('the verified phone number', () {
    Future<SessionManager> byCode() async {
      final session = make();
      await session.signInWithCode(challengeId: 'chal-0001', code: '123456', phone: phone);
      expect(session.verifiedPhone, phone);
      return session;
    }

    test('is not kept when the code is refused', () async {
      gateway.codeError = const ApiFailure(FailureKind.unauthorized, status: 401);
      final session = make();
      await expectLater(session.signInWithCode(challengeId: 'chal-0001', code: '000000', phone: phone), throwsA(isA<ApiFailure>()));
      expect(session.verifiedPhone, isNull);
    });

    test('is dropped on sign-out', () async {
      final session = await byCode();
      await session.signOut();
      expect(session.verifiedPhone, isNull);
    });

    test('is dropped when the session expires', () async {
      final session = await byCode();
      await session.sessionExpired();
      expect(session.verifiedPhone, isNull);
    });

    test('is dropped when the provider refuses the refresh token', () async {
      gateway.refreshResult = null;
      final session = await byCode();
      await session.accessToken(forceRefresh: true);
      expect(session.verifiedPhone, isNull);
    });

    test('stays through a token refresh', () async {
      final session = await byCode();
      await session.accessToken(forceRefresh: true);
      expect(session.verifiedPhone, phone);
    });

    test('is dropped by a browser sign-in', () async {
      final session = await byCode();
      await session.signIn();
      expect(session.verifiedPhone, isNull);
    });

    test('can be forgotten without ending the session', () async {
      final session = await byCode();
      session.forgetVerifiedPhone();
      expect(session.verifiedPhone, isNull);
      expect(session.status.value, SessionStatus.signedIn);
    });

    test('is not stored, so a restored session does not have it', () async {
      await byCode();
      final restarted = make();
      await restarted.restore();
      expect(restarted.status.value, SessionStatus.signedIn);
      expect(restarted.verifiedPhone, isNull);
    });
  });
}
