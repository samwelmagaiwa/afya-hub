import '../../core/errors/api_failure.dart';
import '../../l10n/app_localizations.dart';

/// A calm, translated sentence for a failure. The server's own text is never used: it can name internals or be in
/// the wrong language. [conflict] and [notFound] let a screen say something more specific for those two cases.
String failureMessage(AppLocalizations l, Object error, {String? conflict, String? notFound, String? ruleViolation}) {
  if (error is! ApiFailure) return l.errUnexpected;
  switch (error.kind) {
    case FailureKind.network:
      return l.errNetwork;
    case FailureKind.timeout:
      return l.errTimeout;
    case FailureKind.unauthorized:
      return l.errUnauthorized;
    case FailureKind.forbidden:
      return l.errForbidden;
    case FailureKind.notFound:
      return notFound ?? l.errNotFound;
    case FailureKind.conflict:
      return conflict ?? l.errConflict;
    case FailureKind.invalid:
      return l.errInvalid;
    case FailureKind.ruleViolation:
      return ruleViolation ?? l.errRule;
    case FailureKind.rateLimited:
      final s = error.retryAfter?.inSeconds;
      return s == null ? l.errRateLimitedShort : l.errRateLimited(s.toString());
    case FailureKind.server:
      final ref = error.reference;
      return ref == null ? l.errServer : l.errServerRef(ref);
    case FailureKind.unexpectedResponse:
      return l.errUnexpected;
    case FailureKind.notConfigured:
      return l.errNotConfigured;
    case FailureKind.cancelled:
      return l.errCancelled;
  }
}
