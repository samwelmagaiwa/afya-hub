import 'package:flutter/foundation.dart';

/// Public, non-secret settings of one build. Everything comes from `--dart-define` (or
/// `--dart-define-from-file=config/env.json`, which is git-ignored; see `config/env.example.json`).
/// Nothing here is a credential: the app is a public OAuth client and never holds a secret.
@immutable
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.issuer,
    required this.clientId,
    required this.redirectUrl,
    required this.privacyNoticeVersion,
    this.allowInsecureHttp = false,
  });

  /// Reads the compile-time values. Missing values stay empty and [isConfigured] is false.
  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
      issuer: String.fromEnvironment('KEYCLOAK_ISSUER'),
      clientId: String.fromEnvironment('KEYCLOAK_CLIENT_ID', defaultValue: 'afya-mobile'),
      redirectUrl: String.fromEnvironment(
        'OAUTH_REDIRECT_URL',
        defaultValue: 'tz.healthcare.afyahub:/oauth2redirect',
      ),
      privacyNoticeVersion: String.fromEnvironment('PRIVACY_NOTICE_VERSION'),
      allowInsecureHttp: bool.fromEnvironment('ALLOW_INSECURE_HTTP'),
    );
  }

  /// Origin of the API, for example `https://api.example.tz`. The access token is only ever sent here.
  final String apiBaseUrl;

  /// Keycloak realm URL, for example `https://id.example.tz/realms/afya`.
  final String issuer;

  /// The public Keycloak client of the mobile app.
  final String clientId;

  /// Custom-scheme redirect the identity provider returns to after sign-in.
  final String redirectUrl;

  /// The privacy notice version in force. The API does not publish it, so it is configuration and must equal
  /// the server's value; a registration with another value is refused.
  final String privacyNoticeVersion;

  /// Development only (a local backend over plain HTTP). Ignored in release builds.
  final bool allowInsecureHttp;

  bool get _insecureAllowed => allowInsecureHttp && !kReleaseMode;

  /// True when the two endpoints are set and use HTTPS (or HTTP while [allowInsecureHttp] is set in a debug build).
  bool get isConfigured => _validUrl(apiBaseUrl) && _validUrl(issuer) && clientId.isNotEmpty;

  /// The API origin as a URI, without a trailing slash and without a path.
  Uri get apiUri => Uri.parse(apiBaseUrl);

  bool get insecureConnectionsAllowed => _insecureAllowed;

  bool _validUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return false;
    if (uri.scheme == 'https') return true;
    return uri.scheme == 'http' && _insecureAllowed;
  }
}
