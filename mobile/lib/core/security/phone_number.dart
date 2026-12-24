import 'package:flutter/foundation.dart';

/// Why a typed number was refused. The screen turns each into a short message; nothing is sent to the server.
enum PhoneNumberProblem { empty, notDigits, wrongLength, wrongPrefix }

/// A Tanzanian mobile number: `+255`, then 9 digits that start with 6 or 7. The server applies the same rule and stays
/// the authority; checking here only saves a round trip and tells the person what is wrong.
@immutable
class PhoneNumber {
  const PhoneNumber._(this.national);

  /// The nine digits after +255.
  final String national;

  /// The form the API takes: `+255712345678`.
  String get e164 => '+255$national';

  /// For the screen: `+255 712 345 678`.
  String get display => '+255 ${national.substring(0, 3)} ${national.substring(3, 6)} ${national.substring(6)}';

  static final _digits = RegExp(r'^[0-9]+$');

  /// Accepts `+255712345678`, `255712345678`, `0712345678` and `712345678`, with spaces and hyphens anywhere. Returns
  /// the number, or the first problem found.
  static ({PhoneNumber? number, PhoneNumberProblem? problem}) parse(String? raw) {
    var text = (raw ?? '').replaceAll(RegExp(r'[ \-]'), '');
    if (text.isEmpty) return (number: null, problem: PhoneNumberProblem.empty);
    final hadPlus = text.startsWith('+');
    if (hadPlus) text = text.substring(1);
    if (text.isEmpty || !_digits.hasMatch(text)) return (number: null, problem: PhoneNumberProblem.notDigits);
    if (text.startsWith('255')) {
      text = text.substring(3);
    } else if (text.startsWith('0') && !hadPlus) {
      text = text.substring(1);
    } else if (hadPlus) {
      // A plus sign with another country code.
      return (number: null, problem: PhoneNumberProblem.wrongPrefix);
    }
    if (text.length != 9) return (number: null, problem: PhoneNumberProblem.wrongLength);
    if (text[0] != '6' && text[0] != '7') return (number: null, problem: PhoneNumberProblem.wrongPrefix);
    return (number: PhoneNumber._(text), problem: null);
  }

  // A number must never reach a log or an error report by accident.
  @override
  String toString() => 'PhoneNumber(<redacted>)';

  @override
  bool operator ==(Object other) => other is PhoneNumber && other.national == national;

  @override
  int get hashCode => national.hashCode;
}
