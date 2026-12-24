import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/token_store.dart';

class MemoryStore implements TokenStore {
  AuthTokens? stored;
  int clears = 0;

  @override
  Future<AuthTokens?> read() async => stored;

  @override
  Future<void> write(AuthTokens tokens) async => stored = tokens;

  @override
  Future<void> clear() async {
    stored = null;
    clears++;
  }
}

class FakeGateway implements AuthGateway {
  AuthTokens signInResult = const AuthTokens(accessToken: 'a1', refreshToken: 'r1');
  AuthTokens? refreshResult = const AuthTokens(accessToken: 'a2', refreshToken: 'r2');
  Object? refreshError;
  int refreshCalls = 0;
  String? endedWith;
  bool endSessionFails = false;

  @override
  Future<AuthTokens> signIn() async => signInResult;

  /// What [signInWithCode] does: a result, or an error thrown when [codeError] is set.
  AuthTokens codeResult = const AuthTokens(accessToken: 'c1', refreshToken: 'cr1');
  Object? codeError;
  final codes = <({String challengeId, String code})>[];

  @override
  Future<AuthTokens> signInWithCode({required String challengeId, required String code}) async {
    codes.add((challengeId: challengeId, code: code));
    if (codeError != null) throw codeError!;
    return codeResult;
  }

  @override
  Future<AuthTokens?> refresh(String refreshToken) async {
    refreshCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (refreshError != null) throw refreshError!;
    return refreshResult;
  }

  @override
  Future<void> endSession(String? idToken) async {
    endedWith = idToken;
    if (endSessionFails) throw StateError('offline');
  }
}
