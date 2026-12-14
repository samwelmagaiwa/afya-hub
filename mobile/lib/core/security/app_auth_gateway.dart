import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

import '../config/app_config.dart';
import '../errors/api_failure.dart';
import '../storage/token_store.dart';
import 'session.dart';

/// Authorization Code flow with PKCE (S256) through AppAuth: the system browser shows the Keycloak page, so the
/// app never sees a password or a one-time code. The realm and the client come from [AppConfig].
class AppAuthGateway implements AuthGateway {
  AppAuthGateway(this._config, [FlutterAppAuth? appAuth]) : _appAuth = appAuth ?? const FlutterAppAuth();

  final AppConfig _config;
  final FlutterAppAuth _appAuth;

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
