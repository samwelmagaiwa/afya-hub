import '../../../../core/errors/api_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/failure_message.dart';

/// The sentence for a failed "send me a code". A 429 never says which limit tripped (the server does not tell), and a
/// 503 means the SMS sender is not set up. Everything else is the shared translated message.
String otpRequestFailureMessage(AppLocalizations l, ApiFailure e) {
  if (e.kind == FailureKind.rateLimited) {
    final s = e.retryAfter?.inSeconds;
    return s == null ? l.otpRateLimitedShort : l.otpRateLimited(s.toString());
  }
  if (e.status == 503) return l.otpUnavailable;
  return failureMessage(l, e);
}
