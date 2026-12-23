library;

// Small helpers to read the API's JSON strictly. A wrong shape throws [FormatException], which the API client
// turns into an "unexpected response" failure.

typedef Json = Map<String, dynamic>;

String reqString(Json j, String key) {
  final v = j[key];
  if (v is String) return v;
  throw FormatException('string expected: $key');
}

String? optString(Json j, String key) {
  final v = j[key];
  if (v == null) return null;
  if (v is String) return v;
  throw FormatException('string expected: $key');
}

bool reqBool(Json j, String key) {
  final v = j[key];
  if (v is bool) return v;
  throw FormatException('bool expected: $key');
}

bool? optBool(Json j, String key) {
  final v = j[key];
  if (v == null) return null;
  if (v is bool) return v;
  throw FormatException('bool expected: $key');
}

int reqInt(Json j, String key) {
  final v = j[key];
  if (v is int) return v;
  if (v is num) return v.toInt();
  throw FormatException('int expected: $key');
}

double reqDouble(Json j, String key) {
  final v = j[key];
  if (v is num) return v.toDouble();
  throw FormatException('number expected: $key');
}

DateTime reqDateTime(Json j, String key) => DateTime.parse(reqString(j, key)).toUtc();

DateTime? optDateTime(Json j, String key) {
  final s = optString(j, key);
  return s == null ? null : DateTime.parse(s).toUtc();
}

/// A `yyyy-MM-dd` date as a UTC midnight.
DateTime? optDate(Json j, String key) {
  final s = optString(j, key);
  return s == null ? null : DateTime.parse(s);
}

Json reqObject(Json j, String key) {
  final v = j[key];
  if (v is Map<String, dynamic>) return v;
  throw FormatException('object expected: $key');
}

List<T> objectList<T>(Json j, String key, T Function(Json) parse) {
  final v = j[key];
  if (v == null) return const [];
  if (v is! List) throw FormatException('array expected: $key');
  return v
      .map((e) {
        if (e is! Map<String, dynamic>) throw FormatException('object expected in $key');
        return parse(e);
      })
      .toList(growable: false);
}

/// An enum that is read from, and written to, the API as a fixed string. Unknown values are kept as
/// [fallback], so a newer server never crashes an older app.
mixin WireEnum on Enum {
  String get wire;
}

T parseWire<T extends WireEnum>(List<T> values, Object? raw, T fallback) {
  for (final v in values) {
    if (v.wire == raw) return v;
  }
  return fallback;
}
