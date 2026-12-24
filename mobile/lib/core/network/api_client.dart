import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/api_failure.dart';

/// Supplies the bearer token. [forceRefresh] is used once after a 401.
abstract class AccessTokenSource {
  Future<String?> accessToken({bool forceRefresh = false});

  /// Called when the server still refuses a fresh token: the session is over.
  Future<void> sessionExpired();
}

typedef JsonObject = Map<String, dynamic>;

/// The only place that talks HTTP to the platform API.
///
/// Rules it enforces: every path is under `/api/v1/`; the token is sent only to the configured origin; a body is
/// JSON with a declared length; `Idempotency-Key` is sent only when the caller passes one; problem details are
/// reduced to a [ApiFailure] (the server text is dropped); nothing is logged.
class ApiClient {
  ApiClient({
    required this.config,
    required http.Client httpClient,
    required this.tokens,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient;

  final AppConfig config;
  final AccessTokenSource tokens;
  final Duration timeout;
  final http.Client _http;

  Future<T> getObject<T>(String path, T Function(JsonObject) parse, {Map<String, String?>? query}) async {
    final json = await _send('GET', path, query: query);
    return _decode(() => parse(_asObject(json)));
  }

  Future<List<T>> getList<T>(String path, T Function(JsonObject) parse, {Map<String, String?>? query}) async {
    final json = await _send('GET', path, query: query);
    return _decode(() {
      if (json is! List) throw const FormatException('array expected');
      return json.map((e) => parse(_asObject(e))).toList(growable: false);
    });
  }

  Future<T> postObject<T>(
    String path,
    T Function(JsonObject) parse, {
    Object? body,
    String? idempotencyKey,
  }) async {
    final json = await _send('POST', path, body: body, idempotencyKey: idempotencyKey);
    return _decode(() => parse(_asObject(json)));
  }

  Future<List<T>> postList<T>(String path, T Function(JsonObject) parse, {Object? body}) async {
    final json = await _send('POST', path, body: body);
    return _decode(() {
      if (json is! List) throw const FormatException('array expected');
      return json.map((e) => parse(_asObject(e))).toList(growable: false);
    });
  }

  /// Replaces a whole list (`PUT`), answered with the list now in force.
  Future<List<T>> putList<T>(String path, T Function(JsonObject) parse, {required Object body}) async {
    final json = await _send('PUT', path, body: body);
    return _decode(() {
      if (json is! List) throw const FormatException('array expected');
      return json.map((e) => parse(_asObject(e))).toList(growable: false);
    });
  }

  /// Replaces one object (`PUT`), answered with the object now in force.
  Future<T> putObject<T>(String path, T Function(JsonObject) parse, {required Object body}) async {
    final json = await _send('PUT', path, body: body);
    return _decode(() => parse(_asObject(json)));
  }

  /// Changes only the fields sent (`PATCH`).
  Future<T> patchObject<T>(String path, T Function(JsonObject) parse, {required Object body}) async {
    final json = await _send('PATCH', path, body: body);
    return _decode(() => parse(_asObject(json)));
  }

  /// For answers with no body (204).
  Future<void> postNoContent(String path, {Object? body}) async {
    await _send('POST', path, body: body);
  }

  /// For answers with no body (204).
  Future<void> deleteNoContent(String path) async {
    await _send('DELETE', path);
  }

  Future<T> deleteObject<T>(String path, T Function(JsonObject) parse) async {
    final json = await _send('DELETE', path);
    return _decode(() => parse(_asObject(json)));
  }

  /// For an unauthenticated call (the public emergency guidance).
  Future<T> getPublicObject<T>(String path, T Function(JsonObject) parse, {Map<String, String?>? query}) async {
    final json = await _send('GET', path, query: query, authenticated: false);
    return _decode(() => parse(_asObject(json)));
  }

  /// For an unauthenticated `POST` (phone sign-in, where the caller has no account or token yet).
  Future<T> postPublicObject<T>(String path, T Function(JsonObject) parse, {required Object body}) async {
    final json = await _send('POST', path, body: body, authenticated: false);
    return _decode(() => parse(_asObject(json)));
  }

  JsonObject _asObject(Object? json) {
    if (json is! Map<String, dynamic>) throw const FormatException('object expected');
    return json;
  }

  T _decode<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const ApiFailure(FailureKind.unexpectedResponse);
    } on TypeError {
      throw const ApiFailure(FailureKind.unexpectedResponse);
    }
  }

  Uri _uri(String path, Map<String, String?>? query) {
    if (!path.startsWith('/api/v1/')) {
      throw ArgumentError('Every call goes under /api/v1/');
    }
    final base = config.apiUri;
    final params = <String, String>{
      for (final e in (query ?? const <String, String?>{}).entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    return base.replace(path: path, queryParameters: params.isEmpty ? null : params);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String?>? query,
    Object? body,
    String? idempotencyKey,
    bool authenticated = true,
  }) async {
    if (!config.isConfigured) throw const ApiFailure(FailureKind.notConfigured);
    final uri = _uri(path, query);
    var response = await _once(method, uri, body, idempotencyKey, authenticated, forceRefresh: false);
    if (response.statusCode == 401 && authenticated) {
      response = await _once(method, uri, body, idempotencyKey, authenticated, forceRefresh: true);
      if (response.statusCode == 401) {
        await tokens.sessionExpired();
      }
    }
    return _handle(response);
  }

  Future<http.Response> _once(
    String method,
    Uri uri,
    Object? body,
    String? idempotencyKey,
    bool authenticated, {
    required bool forceRefresh,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (authenticated) {
      final token = await tokens.accessToken(forceRefresh: forceRefresh);
      if (token == null || token.isEmpty) throw const ApiFailure(FailureKind.unauthorized, status: 401);
      headers['Authorization'] = 'Bearer $token';
    }
    if (idempotencyKey != null) headers['Idempotency-Key'] = idempotencyKey;
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiFailure(FailureKind.timeout);
    } on SocketException {
      throw const ApiFailure(FailureKind.network);
    } on http.ClientException {
      throw const ApiFailure(FailureKind.network);
    } on HandshakeException {
      throw const ApiFailure(FailureKind.network);
    }
  }

  Object? _handle(http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (response.bodyBytes.isEmpty) return null;
      try {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw const ApiFailure(FailureKind.unexpectedResponse);
      }
    }
    throw _failure(response);
  }

  ApiFailure _failure(http.Response response) {
    final status = response.statusCode;
    var fields = const <String>[];
    String? reference;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final f = decoded['fields'];
        if (f is List) fields = f.whereType<String>().toList(growable: false);
        final r = decoded['reference'];
        if (r is String) reference = r;
      }
    } on Object {
      // Not a problem document (for example an HTML error page from a proxy). The status alone is enough.
    }
    Duration? retryAfter;
    if (status == 429) {
      final seconds = int.tryParse(response.headers['retry-after'] ?? '');
      if (seconds != null) retryAfter = Duration(seconds: seconds.clamp(1, 3600));
    }
    return ApiFailure(
      ApiFailure.kindForStatus(status),
      status: status,
      retryAfter: retryAfter,
      fields: fields,
      reference: reference,
    );
  }
}
