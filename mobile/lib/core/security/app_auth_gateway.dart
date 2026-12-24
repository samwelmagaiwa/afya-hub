import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/api_failure.dart';
import '../storage/token_store.dart';
import 'session.dart';

/// Authorization Code flow with PKCE (S256) through AppAuth: the system browser shows the Keycloak page, so the
/// app never sees a password. The realm and the client come from [AppConfig].
///
/// Phone sign-in ([signInWithCode]) is the one exception to "the browser does it": the person types an SMS code in
/// the app, and the app posts it to the same realm's token endpoint (direct grant, no password). The code goes in a
/// POST body over TLS and is never logged.
class AppAuthGateway implements AuthGateway {
  AppAuthGateway(
    this._config, [
    FlutterAppAuth? appAuth,
    http.Client? httpClient,
    DateTime Function()? now,
    this._timeout = const Duration(seconds: 20),
  ]) : _appAuth = appAuth ?? const FlutterAppAuth(),
       _http = httpClient ?? http.Client(),
       _now = now ?? DateTime.now;

  final AppConfig _config;
  final FlutterAppAuth _appAuth;
  final http.Client _http;
  final DateTime Function() _now;
  final Duration _timeout;

  static final _challengeShape = RegExp(r'^[A-Za-z0-9-]{8,64}$');
  static final _codeShape = RegExp(r'^[0-9]{6}$');

  static const _scopes = ['openid'];

  @override
  Future<AuthTokens> signIn() async {
    if (!_config.isConfigured) throw const ApiFailure(FailureKind.notConfigured);
    try {
      final result = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          _config.clientId,
          _config.redirectUrl,
          issuer: _config.issuer,
          scopes: _scopes,
          allowInsecureConnections: _config.insecureConnectionsAllowed,
          externalUserAgent: ExternalUserAgent.asWebAuthenticationSession,
        ),
      );
      final access = result.accessToken;
      if (access == null || access.isEmpty) throw const ApiFailure(FailureKind.unexpectedResponse);
      return AuthTokens(
        accessToken: access,
        refreshToken: result.refreshToken,
        idToken: result.idToken,
        expiresAt: result.accessTokenExpirationDateTime?.toUtc(),
      );
    } on FlutterAppAuthUserCancelledException {
      throw const ApiFailure(FailureKind.cancelled);
    } on PlatformException {
      throw const ApiFailure(FailureKind.network);
    }
  }

  @override
  Future<AuthTokens> signInWithCode({required String challengeId, required String code}) async {
    if (!_config.isConfigured) throw const ApiFailure(FailureKind.notConfigured);
    // Refuse a request of the wrong shape here: nothing malformed is sent to the identity provider.
    if (!_challengeShape.hasMatch(challengeId) || !_codeShape.hasMatch(code)) {
      throw const ApiFailure(FailureKind.invalid);
    }
    final issuer = _config.issuer.endsWith('/') ? _config.issuer.substring(0, _config.issuer.length - 1) : _config.issuer;
    final uri = Uri.parse('$issuer/protocol/openid-connect/token');
    final http.Response response;
    try {
      // A form body (application/x-www-form-urlencoded), as the token endpoint requires. No password is sent.
      response = await _http
          .post(
            uri,
            headers: const {'Accept': 'application/json'},
            body: {
              'client_id': _config.clientId,
              'grant_type': 'password',
              'scope': 'openid',
              'otp_challenge': challengeId,
              'otp_code': code,
            },
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiFailure(FailureKind.timeout);
    } on SocketException {
      throw const ApiFailure(FailureKind.network);
    } on http.ClientException {
      throw const ApiFailure(FailureKind.network);
    } on HandshakeException {
      throw const ApiFailure(FailureKind.network);
    }
    final status = response.statusCode;
    if (status == 200) return _tokensFrom(response);
    // Wrong, expired, used and unknown codes are all one answer: 401 invalid_grant (some versions use 400).
    if (status == 401 || (status == 400 && _errorCode(response) == 'invalid_grant')) {
      throw const ApiFailure(FailureKind.unauthorized, status: 401);
    }
    if (status == 429) {
      final seconds = int.tryParse(response.headers['retry-after'] ?? '');
      throw ApiFailure(
        FailureKind.rateLimited,
        status: 429,
        retryAfter: seconds == null ? null : Duration(seconds: seconds.clamp(1, 3600)),
      );
    }
    throw ApiFailure(ApiFailure.kindForStatus(status), status: status);
  }

  AuthTokens _tokensFrom(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) throw const FormatException('object expected');
      final access = decoded['access_token'];
      if (access is! String || access.isEmpty) throw const FormatException('no access token');
      final refresh = decoded['refresh_token'];
      final id = decoded['id_token'];
      final expiresIn = decoded['expires_in'];
      return AuthTokens(
        accessToken: access,
        refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
        idToken: id is String && id.isNotEmpty ? id : null,
        expiresAt: expiresIn is int && expiresIn > 0 ? _now().toUtc().add(Duration(seconds: expiresIn)) : null,
      );
    } on FormatException {
      throw const ApiFailure(FailureKind.unexpectedResponse);
    }
  }

  String? _errorCode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final error = decoded is Map<String, dynamic> ? decoded['error'] : null;
      return error is String ? error : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<AuthTokens?> refresh(String refreshToken) async {
    if (!_config.isConfigured) return null;
    try {
      final result = await _appAuth.token(
        TokenRequest(
          _config.clientId,
          _config.redirectUrl,
          issuer: _config.issuer,
          refreshToken: refreshToken,
          scopes: _scopes,
          allowInsecureConnections: _config.insecureConnectionsAllowed,
        ),
      );
      final access = result.accessToken;
      if (access == null || access.isEmpty) return null;
      return AuthTokens(
        accessToken: access,
        refreshToken: result.refreshToken ?? refreshToken,
        idToken: result.idToken,
        expiresAt: result.accessTokenExpirationDateTime?.toUtc(),
      );
    } on FlutterAppAuthPlatformException catch (e) {
      // The provider answered and refused (expired or revoked refresh token): the session is over.
      if (e.details?.error == 'invalid_grant') return null;
      throw const ApiFailure(FailureKind.network);
    } on PlatformException {
      throw const ApiFailure(FailureKind.network);
    }
  }

  @override
  Future<void> endSession(String? idToken) async {
    if (!_config.isConfigured || idToken == null) return;
    await _appAuth.endSession(
      EndSessionRequest(
        idTokenHint: idToken,
        postLogoutRedirectUrl: _config.redirectUrl,
        issuer: _config.issuer,
        allowInsecureConnections: _config.insecureConnectionsAllowed,
      ),
    );
  }
}
