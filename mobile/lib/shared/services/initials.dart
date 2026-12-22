/// Up to two initials of [name] (first and last word), upper-cased.
///
/// Only for names that are public by design, such as a professional's display name. A patient is never shown by
/// name: the app identifies a patient by their Patient ID (a pseudonymous reference), and the legal name stays in the
/// server's identity vault, read only when the person asks to see it.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  final first = String.fromCharCode(parts.first.runes.first);
  final last = parts.length > 1 ? String.fromCharCode(parts.last.runes.first) : '';
  return (first + last).toUpperCase();
}
