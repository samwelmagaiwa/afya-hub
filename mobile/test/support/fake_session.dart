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
