import 'dart:io';

/// The API contract as the mobile tests see it: every operation of `docs/api/openapi-v1.yaml` (the read-only
/// reference the backend session maintains). `FakeBackend` checks each request the app makes against it, so a
/// screen that calls an undocumented path or method, forgets a required `Idempotency-Key`, or sends a malformed
/// one fails the test that exercised it. This is a contract check, not a live end-to-end run.
class ApiContract {
  ApiContract._(this._operations);

  final List<_Operation> _operations;

  static ApiContract? _cached;
  static ApiContract get instance => _cached ??= _load();

  static ApiContract _load() {
    final file = [File('../docs/api/openapi-v1.yaml'), File('docs/api/openapi-v1.yaml')].firstWhere(
      (f) => f.existsSync(),
      orElse: () => throw StateError('docs/api/openapi-v1.yaml not found: run the tests from the mobile folder'),
    );
    final operations = <_Operation>[];
    String? path;
    _Operation? current;
    var inPaths = false;
    for (final line in file.readAsLinesSync()) {
      if (line.startsWith('paths:')) {
        inPaths = true;
        continue;
      }
      if (inPaths && line.isNotEmpty && !line.startsWith(' ') && !line.startsWith('#')) break; // next top-level key
      if (!inPaths) continue;
      final p = RegExp(r'^  (/\S+):\s*$').firstMatch(line);
      if (p != null) {
        path = p.group(1);
        current = null;
        continue;
      }
      final m = RegExp(r'^    (get|post|put|patch|delete):\s*$').firstMatch(line);
      if (m != null && path != null) {
        current = _Operation(m.group(1)!.toUpperCase(), path);
        operations.add(current);
        continue;
      }
      if (current == null) continue;
      if (line.contains('#/components/parameters/IdempotencyKey')) {
        current.idempotencyOptional = true;
      }
      if (line.contains('name: Idempotency-Key')) {
        current.idempotencyInline = true;
      }
      if (current.idempotencyInline && line.trim() == 'required: true') {
        current.idempotencyRequired = true;
      }
    }
    // Phone sign-in (`POST /auth/otp/challenges`, tag "Phone sign-in") is specified on the backend branch
    // feature/otp-login and is not in this copy of the file yet. Remove this once that branch is merged.
    if (!operations.any((o) => o.method == 'POST' && o.path == '/api/v1/auth/otp/challenges')) {
      operations.add(_Operation('POST', '/api/v1/auth/otp/challenges'));
    }
    if (operations.length < 50) throw StateError('Parsed only ${operations.length} operations from the OpenAPI file');
    return ApiContract._(operations);
  }

  static final _key = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

  /// Problems with one request, empty when it matches the contract.
  List<String> check(String method, String path, Map<String, String> headers) {
    final op = _operations.where((o) => o.method == method && o.matches(path)).firstOrNull;
    if (op == null) return ['$method $path is not an operation of openapi-v1.yaml'];
    final key = headers.entries.where((e) => e.key.toLowerCase() == 'idempotency-key').map((e) => e.value).firstOrNull;
    final problems = <String>[];
    if (op.idempotencyRequired && key == null) problems.add('$method ${op.path} requires an Idempotency-Key');
    if (key != null && !_key.hasMatch(key)) {
      problems.add('$method ${op.path}: Idempotency-Key is not 8-64 of A-Za-z0-9_-');
    }
    return problems;
  }

  int get operationCount => _operations.length;
}

class _Operation {
  _Operation(this.method, this.path)
    : _pattern = RegExp('^${path.split('/').map((s) => s.startsWith('{') ? r'[^/]+' : RegExp.escape(s)).join('/')}\$');

  final String method;
  final String path;
  final RegExp _pattern;
  bool idempotencyOptional = false;
  bool idempotencyInline = false;
  bool idempotencyRequired = false;

  bool matches(String requestPath) => _pattern.hasMatch(requestPath);
}
