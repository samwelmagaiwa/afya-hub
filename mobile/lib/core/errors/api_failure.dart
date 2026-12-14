import 'package:flutter/foundation.dart';

/// What went wrong, in terms the screens can turn into a calm message.
enum FailureKind {
  /// No connection, or the server could not be reached.
  network,

  /// The server did not answer in time.
  timeout,

  /// 401: not signed in, or the session ended.
  unauthorized,

  /// 403: signed in but not allowed.
  forbidden,

  /// 404: not found (also used when the caller may not know it exists).
  notFound,

  /// 409: the state does not allow this, or it was already done.
  conflict,

  /// 400, 411, 413: the request was malformed.
  invalid,

  /// 422: a business rule was broken.
  ruleViolation,

  /// 429: rate limited; see [ApiFailure.retryAfter].
  rateLimited,

  /// 5xx.
  server,

  /// The answer was not what the contract says.
  unexpectedResponse,

  /// The build has no API or identity provider configured.
  notConfigured,

  /// The person closed the sign-in page.
  cancelled,
}

/// One failure of a call to the API or to the identity provider. It carries no server text on purpose: the
/// problem `detail` can name a rule in English and is never shown or logged. [fields] are the names of invalid
/// fields on a 400 (never their values).
@immutable
class ApiFailure implements Exception {
  const ApiFailure(
    this.kind, {
    this.status,
    this.retryAfter,
    this.fields = const [],
    this.reference,
  });

  final FailureKind kind;
  final int? status;

  /// From the `Retry-After` header of a 429.
  final Duration? retryAfter;
  final List<String> fields;

  /// The support reference of a 500, when the server sent one.
  final String? reference;

  /// Maps an HTTP status to a kind.
  static FailureKind kindForStatus(int status) {
    if (status == 401) return FailureKind.unauthorized;
    if (status == 403) return FailureKind.forbidden;
    if (status == 404) return FailureKind.notFound;
    if (status == 409) return FailureKind.conflict;
    if (status == 422) return FailureKind.ruleViolation;
    if (status == 429) return FailureKind.rateLimited;
    if (status == 400 || status == 411 || status == 413) return FailureKind.invalid;
    if (status >= 500) return FailureKind.server;
    return FailureKind.unexpectedResponse;
  }

  /// A failed attempt can be tried again by the person (network and timeouts, rate limit, server).
  bool get retryable =>
      kind == FailureKind.network ||
      kind == FailureKind.timeout ||
      kind == FailureKind.rateLimited ||
      kind == FailureKind.server;

  @override
  String toString() => 'ApiFailure($kind, status: $status)';
}
