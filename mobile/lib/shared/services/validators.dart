import '../../core/security/phone_number.dart';

/// Client-side checks that only save a round trip and give quick feedback. They are never a security control:
/// the server validates every field again and is the authority.
class Validators {
  const Validators._();

  /// Letters (any script), spaces, dots, apostrophes and hyphens; 2 to 120 characters.
  static bool legalName(String v) => RegExp(r"^[\p{L} .'\-]{2,120}$", unicode: true).hasMatch(v.trim());

  /// International format: `+`, then 8 to 15 digits once spaces and hyphens are removed.
  static bool phone(String v) => RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(v.replaceAll(RegExp(r'[ \-]'), ''));

  /// The phone number of a patient record in the form the API takes, or null when it cannot be one. A Tanzanian mobile
  /// may be typed as on the sign-in screen ([PhoneNumber.parse]) and comes back as `+255…`. Any other number must be in
  /// international format ([phone]), except that `+255` followed by 0, 6 or 7 is a mistyped mobile and is refused.
  static String? patientPhone(String v) {
    final mobile = PhoneNumber.parse(v).number;
    if (mobile != null) return mobile.e164;
    final t = v.replaceAll(RegExp(r'[ \-]'), '');
    return phone(t) && !RegExp(r'^\+255[067]').hasMatch(t) ? t : null;
  }

  /// A Tanzanian mobile-money number as the payout API takes it: `+255`, `255` or `0`, then 6 or 7 and eight digits,
  /// once spaces and hyphens are removed. The server normalises and checks again.
  static bool tzMobileNumber(String v) {
    final t = v.replaceAll(RegExp(r'[ \-]'), '');
    return RegExp(r'^(\+255|255|0)[67][0-9]{8}$').hasMatch(t);
  }

  /// 3 to 30 letters, digits, `/`, `.`, `_` or `-`.
  static bool registrationNumber(String v) => RegExp(r'^[A-Za-z0-9/._\-]{3,30}$').hasMatch(v.trim());

  static bool lengthBetween(String v, int min, int max) {
    final n = v.trim().length;
    return n >= min && n <= max;
  }

  /// A date the person was born on: in the past and at most [maxYears] years ago. With [minYearsAgo] set, the
  /// person must be younger than that (for a dependant, under 18).
  static bool birthDate(DateTime d, {int maxYears = 130, int? youngerThanYears, DateTime? now}) {
    final t = now ?? DateTime.now();
    final today = DateTime(t.year, t.month, t.day);
    if (!d.isBefore(today)) return false; // strictly in the past
    final oldest = DateTime(today.year - maxYears, today.month, today.day);
    if (d.isBefore(oldest)) return false;
    if (youngerThanYears != null) {
      final limit = DateTime(today.year - youngerThanYears, today.month, today.day);
      if (!d.isAfter(limit)) return false;
    }
    return true;
  }

  /// Latitude and longitude inside Tanzania, as the API requires.
  static bool inTanzania(double lat, double lon) => lat >= -11.8 && lat <= -0.9 && lon >= 29.3 && lon <= 40.5;
}
