/// Tanzania keeps one time zone all year (East Africa Time, UTC+3, no daylight saving). Appointments are physical
/// events there, so times are shown and sent in EAT whatever zone the phone is set to.
const eastAfricaOffset = Duration(hours: 3);

/// The wall-clock time in EAT for an instant, as a UTC-flagged [DateTime] so no device zone is applied again.
DateTime toEat(DateTime instant) => instant.toUtc().add(eastAfricaOffset);

/// Midnight (EAT) at the start of the calendar day of [instant], as an instant.
DateTime startOfEatDay(DateTime instant) {
  final eat = toEat(instant);
  return DateTime.utc(eat.year, eat.month, eat.day).subtract(eastAfricaOffset);
}

/// ISO 8601 with the +03:00 offset, for the `from` and `to` query parameters.
String isoWithEat(DateTime instant) {
  final e = toEat(instant);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${e.year.toString().padLeft(4, '0')}-${two(e.month)}-${two(e.day)}T${two(e.hour)}:${two(e.minute)}:${two(e.second)}+03:00';
}
