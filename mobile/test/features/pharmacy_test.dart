import 'dart:convert';

import 'package:afya_hub/features/patient/pharmacy/presentation/medicine_search_screen.dart';
import 'package:afya_hub/features/patient/pharmacy/presentation/pharmacy_shares_screen.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/location_service.dart';
import 'package:afya_hub/features/patient/pharmacy/presentation/share_prescription_screen.dart';
import 'package:afya_hub/features/provider/pharmacy/presentation/dispense_screen.dart';
import 'package:afya_hub/features/provider/pharmacy/presentation/pharmacy_counter_screen.dart';
import 'package:afya_hub/shared/models/pharmacy_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

Map<String, Object?> shareJson({String status = 'WAITING', String? reason}) => {
  'id': 'sh1',
  'prescriptionId': 'rx1',
  'facilityId': 'f1',
  'facilityName': 'Mwenge Pharmacy',
  'status': status,
  'sharedAt': DateTime.now().toUtc().toIso8601String(),
  'expiresAt': DateTime.now().toUtc().add(const Duration(days: 3)).toIso8601String(),
  'rejectionReason': reason,
  'dispensings': <Object>[],
};

Map<String, Object?> pharmacistShareJson({int remaining = 21}) => {
  'id': 'sh1',
  'status': 'WAITING',
  'patientReference': 'PTZ-ABCDE-FGHJK',
  'prescriberName': 'Dr Amina Mushi',
  'professionCode': 'MEDICAL_PRACTITIONER',
  'issuedAt': DateTime.now().toUtc().toIso8601String(),
  'prescriptionExpiresAt': DateTime.now().toUtc().add(const Duration(days: 30)).toIso8601String(),
  'expiresAt': DateTime.now().toUtc().add(const Duration(days: 3)).toIso8601String(),
  'items': [
    {
      'line': 1,
      'medicine': 'Amoxicillin',
      'strength': '500 mg',
      'form': 'capsule',
      'route': 'ORAL',
      'dose': '1 capsule',
      'frequency': '3 times a day',
      'durationDays': 7,
      'quantity': 21,
      'quantityUnit': 'capsules',
      'instructions': null,
      'dispensedQuantity': 21 - remaining,
      'remainingQuantity': remaining,
    },
  ],
  'dispensings': <Object>[],
};

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Patient and the pharmacy', () {
    FakeBackend searching() => FakeBackend()
      ..json('GET /api/v1/facilities/search', [
        {
          'id': 'f1',
          'displayName': 'Mwenge Pharmacy',
          'facilityType': 'PHARMACY',
          'jurisdiction': 'TZ-MAINLAND',
          'addressText': 'Plot 3, Mwenge',
        },
      ]);

    Future<void> search(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), 'Mwenge');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    testWidgets('sending says what the pharmacy will see and needs a yes', (tester) async {
      final backend = searching()
        ..json('POST /api/v1/pharmacy-shares', shareJson(), status: 201)
        ..json('GET /api/v1/patients/me/pharmacy-shares', {'items': [shareJson()]});
      await pumpScreen(tester, const SharePrescriptionScreen(prescriptionId: 'rx1'), backend);
      await tester.pumpAndSettle();
      await search(tester);

      await tapOn(tester, find.text('Mwenge Pharmacy'));
      expect(find.textContaining('not your name'), findsOneWidget);
      await tapOn(tester, find.text('Back'));
      expect(backend.sent('POST', '/api/v1/pharmacy-shares'), isEmpty);

      await tapOn(tester, find.text('Mwenge Pharmacy'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Send'));
      final r = backend.sent('POST', '/api/v1/pharmacy-shares').single;
      expect(jsonDecode(r.body), {'prescriptionId': 'rx1', 'facilityId': 'f1'});
      expect(find.text('Waiting'), findsOneWidget);
    });

    testWidgets('a prescription already at a pharmacy is explained without the server text', (tester) async {
      final backend = searching()..on('POST /api/v1/pharmacy-shares', (_) => problem(409));
      await pumpScreen(tester, const SharePrescriptionScreen(prescriptionId: 'rx1'), backend);
      await tester.pumpAndSettle();
      await search(tester);

      await tapOn(tester, find.text('Mwenge Pharmacy'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Send'));

      expect(find.textContaining('already at a pharmacy'), findsOneWidget);
      expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
    });

    testWidgets('taking it back needs a yes; a closed share cannot be taken back', (tester) async {
      var revoked = false;
      final backend = FakeBackend()
        ..on('GET /api/v1/patients/me/pharmacy-shares',
            (_) => jsonResponse({'items': [shareJson(status: revoked ? 'REVOKED' : 'WAITING')]}))
        ..on('POST /api/v1/pharmacy-shares/sh1/revocation', (_) {
          revoked = true;
          return jsonResponse(shareJson(status: 'REVOKED'));
        });
      await pumpScreen(tester, const PharmacySharesScreen(), backend);
      await tester.pumpAndSettle();

      await tapOn(tester, find.widgetWithText(FilledButton, 'Take back'));
      await tapOn(tester, find.text('Back'));
      expect(backend.sent('POST', '/api/v1/pharmacy-shares'), isEmpty);

      await tapOn(tester, find.widgetWithText(FilledButton, 'Take back'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Take back').last);
      expect(backend.sent('POST', '/api/v1/pharmacy-shares/sh1/revocation'), hasLength(1));
      expect(find.text('Taken back'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Take back'), findsNothing);
    });
  });

  group('Pharmacy counter', () {
    testWidgets('lists the pharmacist\'s pharmacy and who is waiting, by Patient ID', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/pharmacies/mine', {
          'items': [
            {'facilityId': 'f1', 'name': 'Mwenge Pharmacy', 'addressText': 'Plot 3, Mwenge'},
          ],
        })
        ..json('GET /api/v1/pharmacies/f1/prescription-shares', {
          'items': [
            {
              'shareId': 'sh1',
              'status': 'WAITING',
              'patientReference': 'PTZ-ABCDE-FGHJK',
              'prescriberName': 'Dr Amina Mushi',
              'professionCode': 'MEDICAL_PRACTITIONER',
              'sharedAt': DateTime.now().toUtc().toIso8601String(),
              'expiresAt': DateTime.now().toUtc().add(const Duration(days: 3)).toIso8601String(),
              'itemCount': 1,
            },
          ],
        });
      await pumpScreen(tester, const PharmacyCounterScreen(), backend);
      await tester.pumpAndSettle();

      expect(find.text('Mwenge Pharmacy'), findsOneWidget);
      expect(find.textContaining('PTZ-ABCDE-FGHJK'), findsOneWidget);
    });

    Future<FakeBackend> openDispense(WidgetTester tester, {List<int>? outcomes}) async {
      var calls = 0;
      final backend = FakeBackend()
        ..json('GET /api/v1/pharmacy-shares/sh1', pharmacistShareJson())
        ..on('POST /api/v1/pharmacy-shares/sh1/dispensings', (_) {
          final status = outcomes == null ? 201 : outcomes[calls++];
          return status == 201 ? jsonResponse({}, status: 201) : problem(status);
        });
      await pumpScreen(tester, const DispenseScreen(shareId: 'sh1'), backend);
      await tester.pumpAndSettle();
      return backend;
    }

    Future<void> fill(WidgetTester tester, {String quantity = '14', String batch = 'LOT-7/A'}) async {
      await tester.enterText(find.byKey(const Key('quantity-1')), quantity);
      await tester.enterText(find.byKey(const Key('batch-1')), batch);
      await tapOn(tester, find.byKey(const Key('expiry-1')));
      await tapOn(tester, find.text('OK'));
    }

    final record = find.widgetWithText(FilledButton, 'Record dispensing');

    testWidgets('nothing is recorded without valid input and the review tick', (tester) async {
      final backend = await openDispense(tester);

      await tapOn(tester, record);
      expect(find.text('Enter a quantity for at least one item.'), findsOneWidget);

      await fill(tester, quantity: '22');
      await tapOn(tester, record);
      expect(find.textContaining('Check item 1'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('quantity-1')), '14');
      await tester.enterText(find.byKey(const Key('batch-1')), '<b>');
      await tapOn(tester, record);
      expect(find.textContaining('Check item 1'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('batch-1')), 'LOT-7/A');
      await tapOn(tester, record);
      expect(find.text('Confirm that you have reviewed the prescription.'), findsOneWidget);
      expect(backend.sent('POST', '/api/v1/pharmacy-shares'), isEmpty);
    });

    testWidgets('sends lines, never a medicine name, and keeps one key across a retry', (tester) async {
      final backend = await openDispense(tester, outcomes: [500, 201]);
      await fill(tester);
      await tapOn(tester, find.text('I have reviewed this prescription'));

      await tapOn(tester, record);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Record dispensing').last);
      await tapOn(tester, record);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Record dispensing').last);

      final sent = backend.sent('POST', '/api/v1/pharmacy-shares/sh1/dispensings').toList();
      expect(sent, hasLength(2));
      expect(sent[0].headers['Idempotency-Key'], matches(keyPattern));
      expect(sent[1].headers['Idempotency-Key'], sent[0].headers['Idempotency-Key']);
      final body = jsonDecode(sent[0].body) as Map<String, dynamic>;
      expect(body.keys, ['lines', 'counselled', 'confirmsPrescriptionReviewed']);
      expect(body['confirmsPrescriptionReviewed'], isTrue);
      final line = (body['lines'] as List).single as Map<String, dynamic>;
      expect(line.keys, ['line', 'quantity', 'batchNumber', 'expiryDate']);
      expect(line['quantity'], 14);
      expect(line['batchNumber'], 'LOT-7/A');
      expect(line['expiryDate'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(sent[0].body, isNot(contains('Amoxicillin')));
    });

    testWidgets('turning it away sends one reason from the list', (tester) async {
      final backend = await openDispense(tester);
      backend.json('POST /api/v1/pharmacy-shares/sh1/rejection', {});

      await tapOn(tester, find.widgetWithText(FilledButton, 'Turn away'));
      await tapOn(tester, find.text('Out of stock'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Turn away').last);

      final r = backend.sent('POST', '/api/v1/pharmacy-shares/sh1/rejection').single;
      expect(jsonDecode(r.body), {'reason': 'OUT_OF_STOCK'});
    });
  });

  group('Finding a medicine', () {
    FakeBackend backend({bool stale = false}) => FakeBackend()
      ..json('GET /api/v1/medicines', {
        'items': [
          {
            'id': 'med1',
            'ingredient': 'Amoxicillin',
            'brand': null,
            'strength': '500 mg',
            'dosageForm': 'CAPSULE',
            'packSize': 21,
            'packUnit': 'capsules',
            'prescriptionRequired': true,
          },
        ],
      })
      ..json('GET /api/v1/medicines/med1/availability', {
        'medicine': <String, Object?>{},
        'items': [
          {
            'facilityId': 'f1',
            'name': 'Mwenge Pharmacy',
            'addressText': 'Plot 3, Mwenge',
            'distanceKm': 1.4,
            'openNow': null,
            'unitPriceTzs': 4800,
            'confirmedAt': DateTime.now().toUtc().toIso8601String(),
            'stale': stale,
          },
        ],
      });

    testWidgets('what is typed is not offered to the keyboard to learn, and two letters send nothing', (tester) async {
      final b = backend();
      await pumpScreen(tester, const MedicineSearchScreen(), b);
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enableIMEPersonalizedLearning, isFalse);
      expect(field.enableSuggestions, isFalse);
      await tester.enterText(find.byType(TextField), 'am');
      await tapOn(tester, find.widgetWithText(FilledButton, 'Find a medicine'));
      expect(b.requests, isEmpty);
    });

    testWidgets('shows who has it, with a warning to confirm and no quantity', (tester) async {
      final b = backend(stale: true);
      await pumpScreen(
        tester,
        const MedicineSearchScreen(),
        b,
        location: FakeLocation(const LocationResult(LocationOutcome.ok, searchPlace)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'amox');
      await tapOn(tester, find.widgetWithText(FilledButton, 'Find a medicine'));
      await tapOn(tester, find.textContaining('Amoxicillin'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Show pharmacies near me'));

      expect(find.text('Mwenge Pharmacy'), findsOneWidget);
      expect(find.textContaining('Confirm before you travel'), findsOneWidget);
      expect(find.text('Old information — ask first'), findsOneWidget);
      final sent = b.sent('GET', '/api/v1/medicines/med1/availability').single;
      expect(sent.url.queryParameters, {'lat': '-6.79000', 'lon': '39.21000'});
    });

    testWidgets('without the location nothing is sent', (tester) async {
      final b = backend();
      await pumpScreen(
        tester,
        const MedicineAvailabilityScreen(
          medicine: Medicine(
            id: 'med1',
            ingredient: 'Amoxicillin',
            strength: '500 mg',
            packSize: 21,
            packUnit: 'capsules',
            prescriptionRequired: false,
          ),
        ),
        b,
        location: FakeLocation(const LocationResult(LocationOutcome.denied)),
      );
      await tester.pumpAndSettle();
      await tapOn(tester, find.widgetWithText(FilledButton, 'Show pharmacies near me'));
      expect(b.requests, isEmpty);
    });
  });
}
