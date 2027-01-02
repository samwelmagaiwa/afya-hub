import 'dart:async';
import 'dart:convert';

import 'package:afya_hub/app/afya_app.dart';
import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/core/config/app_config.dart';
import 'package:afya_hub/core/network/api_client.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/discovery_repository.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'api_contract.dart';

const testConfig = AppConfig(
  apiBaseUrl: 'https://api.test',
  issuer: 'https://id.test/realms/afya',
  clientId: 'afya-mobile',
  redirectUrl: 'tz.healthcare.afyahub:/oauth2redirect',
  privacyNoticeVersion: '2026-1',
);

class FakeTokens implements AccessTokenSource {
  FakeTokens({this.token = 'test-token', this.refreshed});

  String? token;

  /// The token returned after a forced refresh; null means the refresh fails.
  String? refreshed;
  int refreshCalls = 0;
  int expiredCalls = 0;

  @override
  Future<String?> accessToken({bool forceRefresh = false}) async {
    if (forceRefresh) {
      refreshCalls++;
      token = refreshed;
    }
    return token;
  }

  @override
  Future<void> sessionExpired() async => expiredCalls++;
}

typedef Responder = FutureOr<http.Response> Function(http.Request request);

http.Response jsonResponse(Object? body, {int status = 200, Map<String, String> headers = const {}}) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json', ...headers},
    );

http.Response emptyResponse(int status) => http.Response('', status);

http.Response problem(int status, {Map<String, String> headers = const {}}) =>
    jsonResponse({'title': 'x', 'status': status, 'detail': 'SECRET SERVER DETAIL'}, status: status, headers: headers);

/// A stand-in for the API. Routes are `"GET /api/v1/appointments"`; a route may also end in `*` to match a prefix.
/// Every request is kept so tests can check headers, bodies and that nothing was sent.
class FakeBackend {
  FakeBackend({this.checkContract = true});

  final routes = <String, Responder>{};
  final requests = <http.Request>[];

  void on(String route, Responder responder) => routes[route] = responder;

  void json(String route, Object? body, {int status = 200}) => on(route, (_) => jsonResponse(body, status: status));

  /// Requests that do not match docs/api/openapi-v1.yaml (see [ApiContract]). A test fails at its end if any exist,
  /// unless the backend was made with `checkContract: false` because the test sends made-up paths on purpose.
  final contractProblems = <String>[];
  final bool checkContract;
  bool _contractGuard = false;

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    if (!_contractGuard) {
      _contractGuard = true;
      addTearDown(() {
        if (checkContract) expect(contractProblems, isEmpty, reason: 'requests that break the API contract');
      });
    }
    contractProblems.addAll(ApiContract.instance.check(request.method, request.url.path, request.headers));
    final exact = '${request.method} ${request.url.path}';
    final responder = routes[exact] ??
        routes.entries.where((e) => e.key.endsWith('*') && exact.startsWith(e.key.substring(0, e.key.length - 1))).map((e) => e.value).firstOrNull;
    if (responder == null) return problem(404);
    return responder(request);
  });

  Iterable<http.Request> sent(String method, String pathPrefix) =>
      requests.where((r) => r.method == method && r.url.path.startsWith(pathPrefix));

  ApiClient apiClient({AccessTokenSource? tokens, AppConfig config = testConfig}) =>
      ApiClient(config: config, httpClient: client, tokens: tokens ?? FakeTokens());
}

class FakeLocation implements LocationService {
  FakeLocation(this.result);
  final LocationResult result;

  @override
  Future<LocationResult> currentPlace() async => result;
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen,
  FakeBackend backend, {
  Locale locale = const Locale('en'),
  LocationService? location,
  List<Override> overrides = const [],
}) async {
  await initializeDateFormatting();
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (count, error) => null,
      overrides: [
        appConfigProvider.overrideWithValue(testConfig),
        apiClientProvider.overrideWithValue(backend.apiClient()),
        if (location != null) locationServiceProvider.overrideWithValue(location),
        ...overrides,
      ],
      child: AfyaApp(home: screen, locale: locale),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

const searchPlace = SearchPlace(-6.79, 39.21);

Map<String, Object?> appointmentJson({
  String id = 'a1',
  String status = 'CONFIRMED',
  String mode = 'FACILITY',
  DateTime? startsAt,
  String? visitAddress,
  String? equipment,
}) {
  final start = startsAt ?? DateTime.now().toUtc().add(const Duration(days: 2));
  return {
    'id': id,
    'status': status,
    'startsAt': start.toIso8601String(),
    'endsAt': start.add(const Duration(minutes: 30)).toIso8601String(),
    'family': 'CONSULTATION',
    'mode': mode,
    'equipmentModel': equipment,
    'providerId': 'p1',
    'providerName': 'Dr Amina Mushi',
    'facilityId': 'f1',
    'facilityName': 'Mikocheni Clinic',
    'facilityAddress': 'Mikocheni, Dar es Salaam',
    'subject': {'publicId': 'PTZ-ABCDE-FGHJK'},
    'visitAddress': visitAddress,
  };
}
