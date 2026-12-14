import 'package:afya_hub/features/patient/provider_discovery/data/location_service.dart';
import 'package:afya_hub/features/patient/provider_discovery/presentation/find_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Map<String, Object?> providerJson() => {
      'providerId': 'prov-1',
      'displayName': 'Dr Amina Mushi',
      'profession': 'MEDICAL_PRACTITIONER',
      'roleAtFacility': 'Physician',
      'facility': {'id': 'f1', 'name': 'Mikocheni Clinic', 'type': 'CLINIC', 'addressText': 'Mikocheni', 'distanceKm': 2.4, 'openNow': true},
    };

Map<String, Object?> page(List<Object> items, {int radius = 5, bool expanded = false}) =>
    {'items': items, 'searchedRadiusKm': radius, 'expanded': expanded};

FakeBackend searchBackend({List<Object> providers = const [], List<Object> facilities = const [], bool expanded = false}) => FakeBackend()
  ..json('GET /api/v1/discovery/providers', page(providers, expanded: expanded))
  ..json('GET /api/v1/discovery/facilities', page(facilities));

void main() {
  testWidgets('starts by asking where to search and sends nothing', (tester) async {
    final backend = searchBackend();
    await pumpScreen(tester, const FindScreen(), backend);
    expect(find.text('Search near where?'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('a picked city searches for providers and facilities near it', (tester) async {
    final backend = searchBackend(providers: [providerJson()]);
    await pumpScreen(tester, const FindScreen(), backend);
    await tester.tap(find.widgetWithText(ActionChip, 'Dodoma'));
    await tester.pumpAndSettle();
    expect(find.text('Dr Amina Mushi'), findsOneWidget);
    expect(find.text('Open now'), findsOneWidget);
    final query = backend.sent('GET', '/api/v1/discovery/providers').single.url.queryParameters;
    expect(double.parse(query['lat']!), closeTo(-6.163, 0.001));
    expect(query.keys, everyElement(isIn(['lat', 'lon', 'size'])));
  });

  testWidgets('the phone position is used once and only for the query', (tester) async {
    final backend = searchBackend(providers: [providerJson()]);
    await pumpScreen(
      tester,
      const FindScreen(),
      backend,
      location: FakeLocation(const LocationResult(LocationOutcome.ok, searchPlace)),
    );
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('Dr Amina Mushi'), findsOneWidget);
    expect(backend.sent('GET', '/api/v1/discovery/providers').single.url.queryParameters['lat'], '-6.79000');
    expect(backend.sent('POST', '/'), isEmpty, reason: 'the position is never sent anywhere else');
  });

  testWidgets('a refused permission says what to do, without a search', (tester) async {
    final backend = searchBackend();
    await pumpScreen(
      tester,
      const FindScreen(),
      backend,
      location: FakeLocation(const LocationResult(LocationOutcome.deniedForever)),
    );
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Location permission was refused'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('no results says how far it looked', (tester) async {
    await pumpScreen(tester, const FindScreen(), searchBackend());
    await tester.tap(find.widgetWithText(ActionChip, 'Arusha'));
    await tester.pumpAndSettle();
    expect(find.text('No results'), findsOneWidget);
    expect(find.textContaining('within 5 km'), findsOneWidget);
  });

  testWidgets('a widened search is explained', (tester) async {
    await pumpScreen(tester, const FindScreen(), searchBackend(providers: [providerJson()], expanded: true));
    await tester.tap(find.widgetWithText(ActionChip, 'Mwanza'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing closer was found'), findsOneWidget);
  });

  testWidgets('a failed search shows a retry, not the server text', (tester) async {
    final backend = FakeBackend()
      ..on('GET /api/v1/discovery/providers', (_) => problem(500))
      ..on('GET /api/v1/discovery/facilities', (_) => problem(500));
    await pumpScreen(tester, const FindScreen(), backend);
    await tester.tap(find.widgetWithText(ActionChip, 'Mbeya'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);
  });

  testWidgets('a provider opens a profile that offers booking and invents no rating', (tester) async {
    await pumpScreen(tester, const FindScreen(), searchBackend(providers: [providerJson()]));
    await tester.tap(find.widgetWithText(ActionChip, 'Dar es Salaam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr Amina Mushi'));
    await tester.pumpAndSettle();
    expect(find.text('Book an appointment'), findsOneWidget);
    expect(find.text('Registration verified'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);
  });
}
