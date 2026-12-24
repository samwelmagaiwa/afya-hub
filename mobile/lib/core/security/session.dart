import 'dart:async';

import 'package:flutter/foundation.dart';

import '../errors/api_failure.dart';
import '../network/api_client.dart';
import '../storage/token_store.dart';
import 'phone_number.dart';

/// Talks to the identity provider (Keycloak). The real one uses AppAuth with PKCE; tests replace it.
abstract class AuthGateway {
  /// Opens the system browser, runs the Authorization Code flow with PKCE and returns the tokens.
  /// Throws [ApiFailure] with [FailureKind.cancelled] when the person closes the page.
  Future<AuthTokens> signIn();

  /// Phone sign-in, second step: sends the SMS code to the identity provider's token endpoint with the challenge id
  /// the API gave for the number. Throws [ApiFailure]: [FailureKind.unauthorized] for a wrong, expired or used code
  /// (the provider gives one answer for all of them), [FailureKind.invalid] for a malformed request.
  Future<AuthTokens> signInWithCode({required String challengeId, required String code});

  /// Exchanges a refresh token. Returns null when the provider no longer accepts it.
  Future<AuthTokens?> refresh(String refreshToken);

  /// Ends the session at the provider. Best effort.
  Future<void> endSession(String? idToken);
}

enum SessionStatus { restoring, signedOut, signedIn }

/// Holds the tokens in memory, mirrors them to secure storage, and refreshes the access token shortly before it
/// expires. Implements [AccessTokenSource] for the API client. Never logs a token.
class SessionManager implements AccessTokenSource {
  SessionManager({
    required AuthGateway gateway,
    required TokenStore store,
    DateTime Function()? now,
  })  : // Named parameters cannot be private, so the fields are set here.
        // ignore: prefer_initializing_formals
        _gateway = gateway,
        // ignore: prefer_initializing_formals
        _store = store,
        _now = now ?? DateTime.now;

  final AuthGateway _gateway;
  final TokenStore _store;
  final DateTime Function() _now;

  /// How long before expiry the access token is renewed.
  static const _margin = Duration(seconds: 60);

  final ValueNotifier<SessionStatus> status = ValueNotifier(SessionStatus.restoring);
  AuthTokens? _tokens;
  Future<AuthTokens?>? _refreshing;
  PhoneNumber? _verifiedPhone;

  /// The number proved by SMS code for this session, so that a form can start with it. Held in memory only, never
  /// written to storage: null after a browser sign-in, a sign-out or an app restart.
  PhoneNumber? get verifiedPhone => _verifiedPhone;

  /// Drops the number once nothing needs it any more.
  void forgetVerifiedPhone() => _verifiedPhone = null;

  /// Loads a stored session at start-up.
  Future<void> restore() async {
    try {
      _tokens = await _store.read();
    } on Object {
      _tokens = null;
    }
    status.value = _tokens == null ? SessionStatus.signedOut : SessionStatus.signedIn;
  }

  Future<void> signIn() async {
    final tokens = await _gateway.signIn();
    _verifiedPhone = null;
    _tokens = tokens;
    await _store.write(tokens);
    status.value = SessionStatus.signedIn;
  }

  /// Completes a phone sign-in for [phone], the number the challenge was asked for. The tokens are kept exactly as after
  /// the browser sign-in. Never logs the code or the number.
  Future<void> signInWithCode({required String challengeId, required String code, required PhoneNumber phone}) async {
    final tokens = await _gateway.signInWithCode(challengeId: challengeId, code: code);
    _verifiedPhone = phone;
    _tokens = tokens;
    await _store.write(tokens);
    status.value = SessionStatus.signedIn;
  }

  Future<void> signOut() async {
    final idToken = _tokens?.idToken;
    await _clear();
    try {
      await _gateway.endSession(idToken);
    } on Object {
      // Ending the session at the provider is best effort: the local tokens are already gone.
    }
  }

  @override
  Future<void> sessionExpired() => _clear();

  @override
  Future<String?> accessToken({bool forceRefresh = false}) async {
    final current = _tokens;
    if (current == null) return null;
    final stale = current.expiresAt != null && !current.expiresAt!.isAfter(_now().add(_margin));
    if (!forceRefresh && !stale) return current.accessToken;
    final refreshed = await (_refreshing ??= _refresh(current).whenComplete(() => _refreshing = null));
    return refreshed?.accessToken;
  }

  Future<AuthTokens?> _refresh(AuthTokens current) async {
    final refreshToken = current.refreshToken;
    if (refreshToken == null) {
      await _clear();
      return null;
    }
    AuthTokens? next;
    try {
      next = await _gateway.refresh(refreshToken);
    } on ApiFailure {
      // Could not reach the provider: keep the session, let the caller see a network failure.
      rethrow;
    }
    if (next == null) {
      await _clear();
      return null;
    }
    _tokens = next;
    await _store.write(next);
    return next;
  }

  Future<void> _clear() async {
    _tokens = null;
    _verifiedPhone = null;
    try {
      await _store.clear();
    } on Object {
      // Nothing more can be done; the in-memory tokens are gone.
    }
    status.value = SessionStatus.signedOut;
  }
}
