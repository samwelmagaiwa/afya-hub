import 'dart:convert';

import 'package:afya_hub/features/provider/availability/data/availability_repository.dart';
import 'package:afya_hub/features/provider/availability/presentation/availability_screen.dart';
import 'package:afya_hub/features/provider/availability/presentation/publish_availability_screen.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/availability_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Map<String, Object?> slotJson({String id = 's1', String state = 'OPEN', int hoursAhead = 48}) {
  final start = DateTime.now().toUtc().add(Duration(hours: hoursAhead));
  return {
    'id': id,
    'facilityId': 'f1',
    'family': 'CONSULTATION',
    'mode': 'FACILITY',
    'equipmentModel': null,
    'startsAt': start.toIso8601String(),
    'endsAt': start.add(const Duration(minutes: 30)).toIso8601String(),
    'state': state,
  };
}

final facilityJson = {
  'id': 'f1',
  'legalName': 'Mikocheni Clinic Ltd',
  'tradingName': 'Mikocheni Clinic',
  'facilityType': 'CLINIC',
  'status': 'VERIFIED',
  'jurisdiction': 'TZ-MAINLAND',
  'addressText': 'Mikocheni',
  'operational': true,
  'myRole': 'STAFF',
};

void main() {
  group('Availability repository', () {
    test('publishing sends the window, no professional id, and an equipment model only for a home visit', () async {
      final backend = FakeBackend()..json('POST /api/v1/professionals/me/availability', [slotJson()], status: 201);
      final repo = AvailabilityRepository(backend.apiClient());
      final start = DateTime.utc(2030, 5, 1, 4);
      await repo.publish(
        facilityId: 'f1',
        family: ServiceFamily.consultation,
        mode: ServiceMode.facility,
        equipmentModel: EquipmentModel.providerSupplied, // must be dropped: not a home visit
        startsAt: start,
        endsAt: start.add(const Duration(hours: 2)),
        slotMinutes: 30,
      );
      final body = jsonDecode(backend.sent('POST', '/api/v1/professionals/me/availability').single.body) as Map;
      expect(body.keys, containsAll(['facilityId', 'family', 'mode', 'startsAt', 'endsAt', 'slotMinutes']));
      expect(body.containsKey('equipmentModel'), isFalse);
      expect(body.containsKey('professionalId'), isFalse);
      expect(body['startsAt'], '2030-05-01T07:00:00+03:00');

      await repo.publish(
        facilityId: 'f1',
        family: ServiceFamily.nursing,
        mode: ServiceMode.homeVisit,
        equipmentModel: EquipmentModel.patientSupplied,
        startsAt: start,
        endsAt: start.add(const Duration(hours: 1)),
        slotMinutes: 30,
      );
      final second = jsonDecode(backend.sent('POST', '/api/v1/professionals/me/availability').last.body) as Map;
      expect(second['equipmentModel'], 'PATIENT_SUPPLIED');
    });

    test('withdrawing is a DELETE of the slot and accepts an empty 204', () async {
      final backend = FakeBackend()..on('DELETE /api/v1/professionals/me/availability/s1', (_) => emptyResponse(204));
      await AvailabilityRepository(backend.apiClient()).withdraw('s1');
      expect(backend.sent('DELETE', '/api/v1/professionals/me/availability/s1'), hasLength(1));
    });

    test('an unknown state parses as unknown instead of failing', () {
      expect(ProviderSlot.fromJson(slotJson(state: 'SOMETHING_NEW')).state, SlotState.unknown);
    });
  });

  group('Availability screen', () {
    testWidgets('lists open and booked times, and only an open one can be withdrawn', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/professionals/me/availability', [
          slotJson(),
          slotJson(id: 's2', state: 'BOOKED', hoursAhead: 50),
        ])
        ..json('GET /api/v1/facilities/mine', [facilityJson]);
      await pumpScreen(tester, const AvailabilityScreen(), backend);
      expect(find.text('Withdraw'), findsOneWidget);
      expect(find.text('Booked'), findsOneWidget);
    });

    testWidgets('withdrawing asks first, then sends one DELETE', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/professionals/me/availability', [slotJson()])
        ..json('GET /api/v1/facilities/mine', [facilityJson])
        ..on('DELETE /api/v1/professionals/me/availability/s1', (_) => emptyResponse(204));
      await pumpScreen(tester, const AvailabilityScreen(), backend);
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '/api/v1'), isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '/api/v1/professionals/me/availability/s1'), hasLength(1));
      expect(find.text('The time was withdrawn.'), findsOneWidget);
    });

    testWidgets('a conflict on withdraw tells the person to cancel the appointment first', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/professionals/me/availability', [slotJson()])
        ..json('GET /api/v1/facilities/mine', [facilityJson])
        ..on('DELETE /api/v1/professionals/me/availability/s1', (_) => problem(409));
      await pumpScreen(tester, const AvailabilityScreen(), backend);
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
      await tester.pumpAndSettle();
      expect(find.text('A booked time cannot be withdrawn. Cancel the appointment first.'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });

    testWidgets('an empty list says so', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/professionals/me/availability', <Object>[])
        ..json('GET /api/v1/facilities/mine', [facilityJson]);
      await pumpScreen(tester, const AvailabilityScreen(), backend);
      expect(find.text('You have not published any upcoming time yet.'), findsOneWidget);
    });
  });

  group('Publish screen', () {
    testWidgets('the default window (tomorrow 08:00-12:00, 30 min) shows 8 slots and publishes', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/mine', [facilityJson])
        ..json('POST /api/v1/professionals/me/availability', [slotJson()], status: 201);
      await pumpScreen(tester, const PublishAvailabilityScreen(), backend);
      expect(find.text('Slots that will be created: 8'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Publish time'));
      await tester.pumpAndSettle();
      final body = jsonDecode(backend.sent('POST', '/api/v1/professionals/me/availability').single.body) as Map;
      expect(body['facilityId'], 'f1');
      expect(body['slotMinutes'], 30);
      expect(body.containsKey('equipmentModel'), isFalse);
    });

    testWidgets('a window that does not divide into whole slots cannot be sent', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/mine', [facilityJson]);
      await pumpScreen(tester, const PublishAvailabilityScreen(), backend);
      // 240 minutes into 45-minute slots does not divide.
      await tester.tap(find.text('30 minutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('45 minutes').last);
      await tester.pumpAndSettle();
      expect(find.text('The window must divide exactly into slots of the chosen length.'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Publish time'));
      expect(button.onPressed, isNull);
      expect(backend.sent('POST', '/api/v1'), isEmpty);
    });

    testWidgets('a home visit asks who brings the equipment and sends the answer', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/mine', [facilityJson])
        ..json('POST /api/v1/professionals/me/availability', [slotJson()], status: 201);
      await pumpScreen(tester, const PublishAvailabilityScreen(), backend);
      await tester.tap(find.text('At the facility'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home visit').last);
      await tester.pumpAndSettle();
      expect(find.text('Who brings the equipment?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Publish time'));
      await tester.pumpAndSettle();
      final body = jsonDecode(backend.sent('POST', '/api/v1/professionals/me/availability').single.body) as Map;
      expect(body['mode'], 'HOME_VISIT');
      expect(body['equipmentModel'], 'PROVIDER_SUPPLIED');
    });

    testWidgets('a refusal by the server is explained without its detail', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/mine', [facilityJson])
        ..on('POST /api/v1/professionals/me/availability', (_) => problem(422));
      await pumpScreen(tester, const PublishAvailabilityScreen(), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Publish time'));
      await tester.pumpAndSettle();
      expect(find.textContaining('The server refused this time'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });

    testWidgets('someone with no verified facility is told so and sends nothing', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/mine', <Object>[]);
      await pumpScreen(tester, const PublishAvailabilityScreen(), backend);
      expect(find.textContaining('no verified facility'), findsOneWidget);
      expect(backend.sent('POST', '/api/v1'), isEmpty);
    });
  });
}
