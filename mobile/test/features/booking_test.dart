import 'dart:convert';

import 'package:afya_hub/features/patient/appointments/presentation/booking_screen.dart';
import 'package:afya_hub/shared/models/discovery_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final provider = ProviderResult.fromJson({
  'providerId': 'prov-opaque-1',
  'displayName': 'Dr Amina Mushi',
  'profession': 'MEDICAL_PRACTITIONER',
  'facility': {'id': 'f1', 'name': 'Mikocheni Clinic', 'type': 'CLINIC', 'addressText': 'Mikocheni', 'distanceKm': 2.4},
});

Map<String, Object?> slotJson({String id = 's1', String mode = 'FACILITY', String? equipment}) {
  // 06:00 UTC is 09:00 in Tanzania.
  final now = DateTime.now().toUtc().add(const Duration(days: 1));
  final start = DateTime.utc(now.year, now.month, now.day, 6);
  return {
    'id': id,
    'facilityId': 'f1',
    'facilityName': 'Mikocheni Clinic',
    'family': 'CONSULTATION',
    'mode': mode,
    'equipmentModel': equipment,
    'startsAt': start.toIso8601String(),
    'endsAt': start.add(const Duration(minutes: 30)).toIso8601String(),
  };
}

FakeBackend backendWith(List<Object> slots) => FakeBackend()
  ..json('GET /api/v1/discovery/providers/prov-opaque-1/slots', {'items': slots})
  ..json('GET /api/v1/patients/me/dependants', <Object>[]);

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

/// Chooses the 09:00 slot and presses "Next step" once.
Future<void> chooseTimeAndContinue(WidgetTester tester) async {
  await tester.tap(find.text('09:00'));
  await tester.pump();
  await tester.tap(find.text('Next step'));
  await tester.pump();
}

void main() {
  testWidgets('no open slots shows an empty state', (tester) async {
    await pumpScreen(tester, BookingScreen(provider: provider), backendWith([]));
    expect(find.text('No open slots'), findsOneWidget);
  });

  testWidgets('day chips fit a 360 px phone with long Swahili weekday names', (tester) async {
    await pumpScreen(tester, BookingScreen(provider: provider), backendWith([slotJson()]), locale: const Locale('sw'));
    tester.view.physicalSize = const Size(360, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // A RenderFlex overflow is reported as a test exception.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the calendar only lets a day with an open slot be chosen, and a day without one does nothing', (
    tester,
  ) async {
    await pumpScreen(tester, BookingScreen(provider: provider), backendWith([slotJson()]));
    final tomorrow = DateTime.now().toUtc().add(const Duration(days: 1, hours: 3));
    // The day after tomorrow has no slot: its number is in the grid but pressing it must not clear the time list.
    final empty = DateTime.now().toUtc().add(const Duration(days: 2, hours: 3));
    expect(find.text('09:00'), findsOneWidget, reason: 'the first day with slots is shown at once');
    if (empty.month == tomorrow.month) {
      await tester.tap(find.text('${empty.day}'));
      await tester.pump();
      expect(find.text('09:00'), findsOneWidget);
    }
    // Moving between months is only possible when more than one month has slots: here only one, so both arrows are off.
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_left)).onPressed, isNull);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right)).onPressed, isNull);
  });

  testWidgets('a failed slot search can be retried', (tester) async {
    var failing = true;
    final backend = FakeBackend()
      ..on(
        'GET /api/v1/discovery/providers/prov-opaque-1/slots',
        (_) => failing
            ? problem(503)
            : jsonResponse({
                'items': [slotJson()],
              }),
      )
      ..json('GET /api/v1/patients/me/dependants', <Object>[]);
    await pumpScreen(tester, BookingScreen(provider: provider), backend);
    expect(find.text('Try again'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('09:00'), findsOneWidget);
  });

  testWidgets('"Next step" is off until a time is chosen, and the details step is skipped when nothing is asked', (
    tester,
  ) async {
    await pumpScreen(tester, BookingScreen(provider: provider), backendWith([slotJson()]));
    final next = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Next step'));
    expect(next.onPressed, isNull);
    expect(find.text('Send appointment request'), findsNothing);
    await chooseTimeAndContinue(tester);
    // No dependants and a facility visit: straight to the confirmation step.
    expect(find.text('Send appointment request'), findsOneWidget);
    expect(find.text('Who is the appointment for?'), findsNothing);
  });

  testWidgets('back from the confirmation step returns to the time step', (tester) async {
    await pumpScreen(tester, BookingScreen(provider: provider), backendWith([slotJson()]));
    await chooseTimeAndContinue(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('Next step'), findsOneWidget);
    expect(find.text('Send appointment request'), findsNothing);
  });

  testWidgets('booking sends the slot only, with an Idempotency-Key, and no patient or provider id', (tester) async {
    final backend = backendWith([slotJson()])
      ..json('POST /api/v1/appointments', appointmentJson(status: 'PENDING_PROVIDER'));
    await pumpScreen(tester, BookingScreen(provider: provider), backend);
    await chooseTimeAndContinue(tester);
    await tester.tap(find.text('Send appointment request'));
    await tester.pumpAndSettle();
    final request = backend.sent('POST', '/api/v1/appointments').single;
    expect(jsonDecode(request.body), {'slotId': 's1'});
    expect(request.headers['Idempotency-Key'], matches(keyPattern));
    expect(find.text('Your request was sent'), findsOneWidget);
    expect(find.textContaining('12 hours'), findsOneWidget);
  });

  testWidgets('a taken slot shows its own message, and a retry reuses the same key', (tester) async {
    final backend = backendWith([slotJson()])..on('POST /api/v1/appointments', (_) => problem(409));
    await pumpScreen(tester, BookingScreen(provider: provider), backend);
    await chooseTimeAndContinue(tester);
    await tester.tap(find.text('Send appointment request'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Someone else took this slot'), findsOneWidget);
    await tester.tap(find.text('Send appointment request'));
    await tester.pumpAndSettle();
    final keys = backend.sent('POST', '/api/v1/appointments').map((r) => r.headers['Idempotency-Key']).toList();
    expect(keys, hasLength(2));
    expect(keys[0], keys[1]);
  });

  testWidgets('a home visit needs an address and the equipment acknowledgement before anything is sent', (
    tester,
  ) async {
    final backend = backendWith([slotJson(mode: 'HOME_VISIT', equipment: 'PROVIDER_SUPPLIED')])
      ..json('POST /api/v1/appointments', appointmentJson(status: 'PENDING_PROVIDER', mode: 'HOME_VISIT'));
    await pumpScreen(tester, BookingScreen(provider: provider), backend);
    await chooseTimeAndContinue(tester);
    // The details step comes first; "Next step" refuses to go on without a valid address.
    await tester.tap(find.text('Next step'));
    await tester.pump();
    expect(find.text('The address must be 10 to 200 characters.'), findsOneWidget);
    expect(find.text('Send appointment request'), findsNothing);
    expect(backend.sent('POST', '/api/v1/appointments'), isEmpty);

    await tester.enterText(find.byType(TextField), 'Plot 12, Mikocheni B, near the school');
    await tester.tap(find.text('Next step'));
    await tester.pump();
    expect(find.textContaining('Confirm you understand about the equipment'), findsOneWidget);
    expect(find.text('Send appointment request'), findsNothing);
    expect(backend.sent('POST', '/api/v1/appointments'), isEmpty);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Next step'));
    await tester.pump();
    await tester.tap(find.text('Send appointment request'));
    await tester.pumpAndSettle();
    final body = jsonDecode(backend.sent('POST', '/api/v1/appointments').single.body) as Map<String, dynamic>;
    expect(body['slotId'], 's1');
    expect(body['acknowledgedEquipment'], 'PROVIDER_SUPPLIED');
    expect(body['visitAddress'], 'Plot 12, Mikocheni B, near the school');
    expect(body.keys, containsAll(['slotId', 'acknowledgedEquipment', 'visitAddress']));
    expect(body.keys.any((k) => k.toLowerCase().contains('patient') || k.toLowerCase().contains('provider')), isFalse);
  });

  testWidgets('a dependant can be chosen and only their id is sent', (tester) async {
    final backend = FakeBackend()
      ..json('GET /api/v1/discovery/providers/prov-opaque-1/slots', {
        'items': [slotJson()],
      })
      ..json('GET /api/v1/patients/me/dependants', [
        {
          'id': 'dep-1',
          'patientId': 'PTZ-ZZZZZ-11111',
          'relationship': 'CHILD',
          'validUntil': '2030-01-01',
          'inForce': true,
        },
        {
          'id': 'dep-2',
          'patientId': 'PTZ-ZZZZZ-22222',
          'relationship': 'WARD',
          'validUntil': '2020-01-01',
          'inForce': false,
        },
      ])
      ..json('POST /api/v1/appointments', appointmentJson(status: 'PENDING_PROVIDER'));
    await pumpScreen(tester, BookingScreen(provider: provider), backend);
    await chooseTimeAndContinue(tester);
    expect(find.textContaining('PTZ-ZZZZZ-22222'), findsNothing, reason: 'an expired dependant cannot be booked for');
    await tester.tap(find.textContaining('PTZ-ZZZZZ-11111'));
    await tester.pump();
    await tester.tap(find.text('Next step'));
    await tester.pump();
    await tester.tap(find.text('Send appointment request'));
    await tester.pumpAndSettle();
    expect(jsonDecode(backend.sent('POST', '/api/v1/appointments').single.body), {
      'slotId': 's1',
      'dependantId': 'dep-1',
    });
  });
}
