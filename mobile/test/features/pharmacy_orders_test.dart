import 'dart:convert';

import 'package:afya_hub/features/patient/pharmacy/presentation/my_orders_screen.dart';
import 'package:afya_hub/features/patient/pharmacy/presentation/order_detail_screen.dart';
import 'package:afya_hub/features/patient/pharmacy/presentation/place_order_screen.dart';
import 'package:afya_hub/features/provider/pharmacy/presentation/order_review_screen.dart';
import 'package:afya_hub/features/provider/pharmacy/presentation/pharmacy_orders_screen.dart';
import 'package:afya_hub/shared/models/pharmacy_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

Medicine medicine({bool rx = false}) => Medicine(
  id: 'med-1',
  ingredient: 'Paracetamol',
  strength: '500 mg',
  packSize: 20,
  packUnit: 'tablets',
  prescriptionRequired: rx,
);

final offer = MedicineOffer(
  facilityId: 'f1',
  name: 'Mwenge Pharmacy',
  address: 'Plot 3, Mwenge',
  distanceKm: 1.2,
  unitPriceTzs: 2500,
  confirmedAt: DateTime.utc(2026, 12, 20),
  stale: false,
);

Map<String, Object?> orderJson({
  String status = 'SUBMITTED',
  String? shareId,
  String? code,
  int? accepted,
  bool delivery = false,
}) => {
  'id': 'o1',
  'status': status,
  'facilityId': 'f1',
  'pharmacyName': 'Mwenge Pharmacy',
  'patientId': 'PTZ-ABCDE-FGHJK',
  'shareId': shareId,
  'fulfilment': delivery ? 'DELIVERY' : 'PICKUP',
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'respondBy': DateTime.now().toUtc().add(const Duration(hours: 6)).toIso8601String(),
  'lines': [
    {
      'line': 1,
      'medicine': {
        'id': 'med-1',
        'ingredient': 'Paracetamol',
        'brand': null,
        'strength': '500 mg',
        'dosageForm': 'TABLET',
        'packSize': 20,
        'packUnit': 'tablets',
        'prescriptionRequired': shareId != null,
      },
      'quantity': 3,
      'acceptedQuantity': accepted,
      'unitPriceTzs': accepted == null ? null : 2500,
    },
  ],
  'totalTzs': accepted == null ? null : accepted * 2500,
  'rejectionReason': null,
  'handoverCode': code,
  'delivery': delivery ? {'address': 'House 4, Sinza Road, Dar', 'phone': '+255712345678'} : null,
};

Map<String, Object?> shareJson(String id, String facilityId, String status) => {
  'id': id,
  'prescriptionId': 'rx1',
  'facilityId': facilityId,
  'facilityName': 'A pharmacy',
  'status': status,
  'sharedAt': DateTime.utc(2026, 12, 20).toIso8601String(),
  'expiresAt': DateTime.utc(2027, 1, 20).toIso8601String(),
  'rejectionReason': null,
  'dispensings': <Object>[],
};

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(FilledButton, label);

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  group('Patient orders', () {
    testWidgets('a pick-up order is sent once after a yes, with no address', (tester) async {
      final b = FakeBackend()
        ..json('POST /api/v1/pharmacy-orders', orderJson(), status: 201)
        ..json('GET /api/v1/patients/me/pharmacy-orders/o1', orderJson());
      await pumpScreen(tester, PlaceOrderScreen(medicine: medicine(), offer: offer), b);
      await tester.pumpAndSettle();
      await tester.enterText(field('Number of packs'), '3');

      await tapOn(tester, button('Send order'));
      expect(find.textContaining('your Patient ID'), findsOneWidget);
      await tapOn(tester, find.text('Back'));
      expect(b.requests, isEmpty);

      await tapOn(tester, button('Send order'));
      await tapOn(tester, button('Send order').last);
      final sent = b.sent('POST', '/api/v1/pharmacy-orders').single;
      expect(jsonDecode(sent.body), {
        'facilityId': 'f1',
        'fulfilment': 'PICKUP',
        'lines': [
          {'medicineId': 'med-1', 'quantity': 3},
        ],
      });
      expect(sent.headers['Idempotency-Key'], matches(keyPattern));
      expect(find.text('Waiting for pharmacy'), findsOneWidget);
    });

    testWidgets('nothing is sent for a bad quantity or a delivery without address and phone', (tester) async {
      final b = FakeBackend();
      await pumpScreen(tester, PlaceOrderScreen(medicine: medicine(), offer: offer), b);
      await tester.pumpAndSettle();

      await tester.enterText(field('Number of packs'), '0');
      await tapOn(tester, button('Send order'));
      expect(find.textContaining('from 1 to 20'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse, reason: 'the keyboard must not cover the message');

      await tester.enterText(field('Number of packs'), '2');
      await tapOn(tester, find.text('Delivery'));
      await tapOn(tester, button('Send order'));
      expect(find.textContaining('10 to 200'), findsOneWidget);

      await tester.enterText(field('Delivery address'), 'House 4, Sinza Road, Dar');
      await tester.enterText(field('Phone number'), '12');
      await tapOn(tester, button('Send order'));
      expect(find.textContaining('valid phone'), findsOneWidget);
      expect(b.requests, isEmpty);
    });

    testWidgets('a prescription medicine offers only an open prescription sent to this pharmacy', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/patients/me/pharmacy-shares', {
          'items': [shareJson('other', 'f2', 'WAITING'), shareJson('closed', 'f1', 'REVOKED')],
        });
      await pumpScreen(tester, PlaceOrderScreen(medicine: medicine(rx: true), offer: offer), b);
      await tester.pumpAndSettle();

      expect(find.textContaining('needs a prescription'), findsOneWidget);
      await tapOn(tester, button('Send order'));
      expect(b.sent('POST', '/api/v1/pharmacy-orders'), isEmpty);
    });

    testWidgets('a prescription order carries the chosen prescription', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/patients/me/pharmacy-shares', {
          'items': [shareJson('sh1', 'f1', 'WAITING')],
        })
        ..json('POST /api/v1/pharmacy-orders', orderJson(shareId: 'sh1'), status: 201)
        ..json('GET /api/v1/patients/me/pharmacy-orders/o1', orderJson(shareId: 'sh1'));
      await pumpScreen(tester, PlaceOrderScreen(medicine: medicine(rx: true), offer: offer), b);
      await tester.pumpAndSettle();

      await tapOn(tester, find.byType(DropdownButtonFormField<String>));
      await tapOn(tester, find.textContaining('Sent ').last);
      await tapOn(tester, button('Send order'));
      await tapOn(tester, button('Send order').last);

      expect(jsonDecode(b.sent('POST', '/api/v1/pharmacy-orders').single.body)['shareId'], 'sh1');
    });

    testWidgets('a refusal is explained without the server text', (tester) async {
      final b = FakeBackend()..on('POST /api/v1/pharmacy-orders', (_) => problem(422));
      await pumpScreen(tester, PlaceOrderScreen(medicine: medicine(), offer: offer), b);
      await tester.pumpAndSettle();

      await tapOn(tester, button('Send order'));
      await tapOn(tester, button('Send order').last);

      expect(find.textContaining('not accepted'), findsOneWidget);
      expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
    });

    testWidgets('the code appears only after the patient confirms; cancelling asks first', (tester) async {
      var confirmed = false;
      final b = FakeBackend()
        ..on(
          'GET /api/v1/patients/me/pharmacy-orders/o1',
          (_) => jsonResponse(
            confirmed
                ? orderJson(status: 'CONFIRMED', accepted: 2, code: '482913')
                : orderJson(status: 'ACCEPTED', accepted: 2),
          ),
        )
        ..on('POST /api/v1/pharmacy-orders/o1/confirmation', (_) {
          confirmed = true;
          return jsonResponse(orderJson(status: 'CONFIRMED', accepted: 2, code: '482913'));
        });
      await pumpScreen(tester, const OrderDetailScreen(orderId: 'o1'), b);
      await tester.pumpAndSettle();
      expect(find.text('482913'), findsNothing);

      await tapOn(tester, button('Confirm order'));
      await tapOn(tester, button('Confirm order').last);
      expect(b.sent('POST', '/api/v1/pharmacy-orders/o1/confirmation'), hasLength(1));
      expect(find.text('482913'), findsOneWidget);

      await tapOn(tester, button('Cancel order'));
      await tapOn(tester, find.text('Back'));
      expect(b.sent('POST', '/api/v1/pharmacy-orders/o1/cancellation'), isEmpty);
    });

    testWidgets('a finished order has no actions and the list opens in Swahili', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/patients/me/pharmacy-orders', {
          'items': [orderJson(status: 'COMPLETED', accepted: 3)],
        });
      await pumpScreen(tester, const MyOrdersScreen(), b, locale: const Locale('sw'));
      await tester.pumpAndSettle();

      expect(find.text('Limekamilika'), findsOneWidget);
      expect(find.text('Mwenge Pharmacy'), findsOneWidget);
    });
  });

  group('Pharmacist orders', () {
    testWidgets('the queue shows the Patient ID and names no medicine', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/pharmacies/mine', {
          'items': [
            {'facilityId': 'f1', 'name': 'Mwenge Pharmacy', 'addressText': 'Plot 3'},
          ],
        })
        ..json('GET /api/v1/pharmacies/f1/orders', {
          'items': [orderJson()],
        });
      await pumpScreen(tester, const PharmacyOrdersScreen(), b);
      await tester.pumpAndSettle();

      expect(find.textContaining('PTZ-ABCDE-FGHJK'), findsOneWidget);
      expect(find.textContaining('Paracetamol'), findsNothing);
    });

    testWidgets('an accepted order waits for the patient; the pharmacist is not asked to confirm it', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/pharmacy-orders/o1/review', orderJson(status: 'ACCEPTED', accepted: 2));
      await pumpScreen(tester, const OrderReviewScreen(orderId: 'o1'), b);
      await tester.pumpAndSettle();

      expect(find.text('Waiting for the patient'), findsOneWidget);
      expect(find.text('Needs your confirmation'), findsNothing);
      expect(find.textContaining('They can supply'), findsNothing);
    });

    testWidgets('in Swahili the pharmacist is asked for the collection code, in words for the pharmacy', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/pharmacy-orders/o1/review', orderJson(status: 'CONFIRMED', accepted: 2));
      await pumpScreen(tester, const OrderReviewScreen(orderId: 'o1'), b, locale: const Locale('sw'));
      await tester.pumpAndSettle();

      expect(field('Namba ya kupokea (tarakimu 6)'), findsOneWidget);
      expect(find.text('Pakiti zilizoombwa: 3'), findsOneWidget);
      expect(find.textContaining('Zinazopatikana: 2'), findsOneWidget);
      expect(find.textContaining('Uliomba'), findsNothing);
      expect(button('Weka alama kuwa tayari'), findsOneWidget);
    });

    testWidgets('no more than was asked can be accepted; accepting needs a yes', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/pharmacy-orders/o1/review', orderJson())
        ..json('POST /api/v1/pharmacy-orders/o1/decision', orderJson(status: 'ACCEPTED', accepted: 2));
      await pumpScreen(tester, const OrderReviewScreen(orderId: 'o1'), b);
      await tester.pumpAndSettle();
      final supply = find.byType(TextField).first;

      await tester.enterText(supply, '4');
      await tapOn(tester, button('Accept order'));
      expect(find.textContaining('cannot be more'), findsOneWidget);
      await tester.enterText(supply, '0');
      await tapOn(tester, button('Accept order'));
      expect(find.textContaining('reject the order'), findsOneWidget);
      expect(b.sent('POST', '/api/v1/pharmacy-orders'), isEmpty);

      await tester.enterText(supply, '2');
      await tapOn(tester, button('Accept order'));
      await tapOn(tester, button('Accept order').last);
      expect(jsonDecode(b.sent('POST', '/api/v1/pharmacy-orders/o1/decision').single.body), {
        'lines': [
          {'line': 1, 'quantity': 2},
        ],
      });
    });

    testWidgets('refusing needs a reason', (tester) async {
      final b = FakeBackend()..json('GET /api/v1/pharmacy-orders/o1/review', orderJson());
      await pumpScreen(tester, const OrderReviewScreen(orderId: 'o1'), b);
      await tester.pumpAndSettle();

      await tapOn(tester, button('Refuse order'));

      expect(find.text('Choose a reason.'), findsOneWidget);
      expect(b.sent('POST', '/api/v1/pharmacy-orders'), isEmpty);
    });

    testWidgets('handover needs six digits, and a refusal does not echo the server', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/pharmacy-orders/o1/review', orderJson(status: 'READY', accepted: 3, shareId: 'sh1'))
        ..on('POST /api/v1/pharmacy-orders/o1/handover', (_) => problem(422));
      await pumpScreen(tester, const OrderReviewScreen(orderId: 'o1'), b);
      await tester.pumpAndSettle();
      expect(find.textContaining('record the dispensing'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '12');
      await tapOn(tester, button('Hand over'));
      expect(b.sent('POST', '/api/v1/pharmacy-orders'), isEmpty);

      await tester.enterText(find.byType(TextField), '482913');
      await tapOn(tester, button('Hand over'));
      expect(jsonDecode(b.sent('POST', '/api/v1/pharmacy-orders/o1/handover').single.body), {'code': '482913'});
      expect(find.textContaining('Not handed over'), findsOneWidget);
      expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
    });
  });
}
