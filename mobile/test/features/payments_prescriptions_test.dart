import 'dart:convert';

import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/features/common/payments/data/payment_repository.dart';
import 'package:afya_hub/features/common/payments/presentation/payment_screen.dart';
import 'package:afya_hub/features/common/profile/data/account_repository.dart';
import 'package:afya_hub/features/patient/appointments/data/appointment_repository.dart';
import 'package:afya_hub/features/patient/prescriptions/data/prescription_repository.dart';
import 'package:afya_hub/features/patient/prescriptions/presentation/prescriptions_screen.dart';
import 'package:afya_hub/features/provider/prescriptions/presentation/issue_prescription_screen.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/appointment_models.dart';
import 'package:afya_hub/shared/models/prescription_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

Map<String, Object?> priceJson({int total = 25000}) => {
  'serviceAmount': 20000,
  'travelAmount': 3000,
  'consumablesAmount': 0,
  'platformFeeAmount': 1500,
  'taxAmount': 500,
  'totalAmount': total,
  'currency': 'TZS',
};

Map<String, Object?> paymentJson({String status = 'PENDING', List<Object> refunds = const [], bool disputed = false}) =>
    {
      'id': 'pay1',
      'appointmentId': 'a1',
      'status': status,
      'invoiceNumber': 'INV-2026-000123',
      'amounts': priceJson(),
      'provider': 'MOBILE_MONEY',
      'expiresAt': DateTime.now().toUtc().add(const Duration(minutes: 30)).toIso8601String(),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'refundedAmount': 0,
      'refundState': 'NONE',
      'disputed': disputed,
      'refunds': refunds,
    };

Map<String, Object?> prescriptionJson({String status = 'ACTIVE', String medicine = 'Amoxicillin'}) => {
  'id': 'rx1',
  'encounterId': 'e1',
  'status': status,
  'issuedAt': DateTime.now().toUtc().toIso8601String(),
  'expiresAt': DateTime.now().toUtc().add(const Duration(days: 30)).toIso8601String(),
  'prescriberName': 'Dr Amina Mushi',
  'professionCode': 'MEDICAL_PRACTITIONER',
  'patientReference': 'PTZ-ABCDE-FGHJK',
  'items': [
    {
      'medicine': medicine,
      'strength': '500 mg',
      'route': 'ORAL',
      'dose': '1 capsule',
      'frequency': 'three times a day',
      'durationDays': 7,
      'quantity': 21,
      'quantityUnit': 'capsules',
    },
  ],
  if (status == 'CANCELLED') ...{
    'cancelledAt': DateTime.now().toUtc().toIso8601String(),
    'cancellationReason': 'ENTERED_IN_ERROR',
  },
};

Appointment awaitingPayment() => Appointment.fromJson({
  ...appointmentJson(status: 'AWAITING_PAYMENT'),
  'price': priceJson(),
  'paymentDueAt': DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String(),
});

PrescriptionItem sampleItem() => const PrescriptionItem(
  medicine: 'Amoxicillin',
  route: PrescriptionRoute.oral,
  dose: '1 capsule',
  frequency: 'three times a day',
  durationDays: 7,
  quantity: 21,
  quantityUnit: 'capsules',
);

void main() {
  group('Payment endpoints', () {
    test('POST /payments/intents sends the key and only the appointment id', () async {
      final backend = FakeBackend()..json('POST /api/v1/payments/intents', paymentJson(), status: 201);
      final payment = await PaymentRepository(
        backend.apiClient(),
      ).open(appointmentId: 'a1', idempotencyKey: 'key-key-key-1');
      final r = backend.sent('POST', '/api/v1/payments/intents').single;
      expect(r.headers['Idempotency-Key'], 'key-key-key-1');
      expect(jsonDecode(r.body), {'appointmentId': 'a1'}, reason: 'no amount, payer or provider id may be sent');
      expect(payment.status, PaymentStatus.pending);
      expect(payment.amounts.totalAmount, 25000);
      expect(payment.invoiceNumber, 'INV-2026-000123');
    });

    test('GET /payments/{id} reads the status', () async {
      final backend = FakeBackend()..json('GET /api/v1/payments/pay1', paymentJson(status: 'SUCCEEDED'));
      final payment = await PaymentRepository(backend.apiClient()).get('pay1');
      expect(payment.status, PaymentStatus.succeeded);
      expect(payment.status.isFinal, isTrue);
    });

    test('an unknown status does not break reading and is not final', () async {
      final backend = FakeBackend()..json('GET /api/v1/payments/pay1', paymentJson(status: 'SOMETHING_NEW'));
      final payment = await PaymentRepository(backend.apiClient()).get('pay1');
      expect(payment.status, PaymentStatus.unknown);
      expect(payment.status.isFinal, isFalse);
    });

    for (final entry in {
      400: FailureKind.invalid,
      403: FailureKind.forbidden,
      404: FailureKind.notFound,
      409: FailureKind.conflict,
      422: FailureKind.ruleViolation,
      429: FailureKind.rateLimited,
    }.entries) {
      test('${entry.key} on opening a payment becomes ${entry.value.name}, without the server text', () async {
        final backend = FakeBackend()..on('POST /api/v1/payments/intents', (_) => problem(entry.key));
        await expectLater(
          PaymentRepository(backend.apiClient()).open(appointmentId: 'a1', idempotencyKey: 'key-key-key-1'),
          throwsA(
            isA<ApiFailure>()
                .having((f) => f.kind, 'kind', entry.value)
                .having((f) => f.toString(), 'text', isNot(contains('SECRET'))),
          ),
        );
      });
    }

    test('a refund and a dispute are read', () async {
      final backend = FakeBackend()
        ..json(
          'GET /api/v1/payments/pay1',
          paymentJson(
            status: 'SUCCEEDED',
            disputed: true,
            refunds: [
              {
                'id': 'rf1',
                'amount': 25000,
                'reason': 'APPOINTMENT_CANCELLED',
                'status': 'SUCCEEDED',
                'createdAt': DateTime.now().toUtc().toIso8601String(),
              },
            ],
          ),
        );
      final payment = await PaymentRepository(backend.apiClient()).get('pay1');
      expect(payment.disputed, isTrue);
      expect(payment.refunds.single.status, RefundStatus.succeeded);
      expect(payment.refunds.single.reason, RefundReason.appointmentCancelled);
    });
  });

  group('Payment screen', () {
    testWidgets('shows the stored price and the pay button', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, PaymentScreen(appointment: awaitingPayment()), backend);
      expect(find.text('Pay now'), findsOneWidget);
      expect(find.text('TSh 25,000'), findsOneWidget);
      expect(find.text('Consumables'), findsNothing, reason: 'zero lines are left out');
      expect(backend.requests, isEmpty, reason: 'nothing is sent until the person asks to pay');
    });

    testWidgets('paying sends one request with a key and shows what the server says', (tester) async {
      final backend = FakeBackend()..json('POST /api/v1/payments/intents', paymentJson(), status: 201);
      await pumpScreen(
        tester,
        PaymentScreen(appointment: awaitingPayment(), pollEvery: const Duration(hours: 1)),
        backend,
      );
      await tester.tap(find.text('Pay now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final r = backend.sent('POST', '/api/v1/payments/intents').single;
      expect(keyPattern.hasMatch(r.headers['Idempotency-Key']!), isTrue);
      expect(jsonDecode(r.body), {'appointmentId': 'a1'});
      expect(find.text('INV-2026-000123'), findsOneWidget);
      expect(find.text('Check status'), findsOneWidget);
    });

    testWidgets('a failed payment can be tried again with a new key', (tester) async {
      var calls = 0;
      final backend = FakeBackend()
        ..on(
          'POST /api/v1/payments/intents',
          (_) => jsonResponse(paymentJson(status: calls++ == 0 ? 'FAILED' : 'PENDING'), status: 201),
        );
      await pumpScreen(
        tester,
        PaymentScreen(appointment: awaitingPayment(), pollEvery: const Duration(hours: 1)),
        backend,
      );
      await tester.tap(find.text('Pay now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('did not go through'), findsOneWidget);
      await tester.tap(find.text('Pay now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final keys = backend.sent('POST', '/api/v1/payments/intents').map((r) => r.headers['Idempotency-Key']).toList();
      expect(keys, hasLength(2));
      expect(keys[0], isNot(keys[1]));
    });

    testWidgets('a refused payment shows a safe message, never the server text', (tester) async {
      final backend = FakeBackend()..on('POST /api/v1/payments/intents', (_) => problem(409));
      await pumpScreen(tester, PaymentScreen(appointment: awaitingPayment()), backend);
      await tester.tap(find.text('Pay now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Online payments are not switched on yet'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });

    testWidgets('a free appointment has nothing to pay', (tester) async {
      final free = Appointment.fromJson({...appointmentJson(status: 'AWAITING_PAYMENT'), 'price': priceJson(total: 0)});
      await pumpScreen(tester, PaymentScreen(appointment: free), FakeBackend());
      expect(find.text('There is no charge for this appointment.'), findsOneWidget);
      expect(find.text('Pay now'), findsNothing);
    });
  });

  group('Appointment payment fields and statuses', () {
    test('price and due time are read; unknown statuses stay unknown', () {
      final a = awaitingPayment();
      expect(a.status, AppointmentStatus.awaitingPayment);
      expect(a.status.isOpen, isTrue);
      expect(a.price!.totalAmount, 25000);
      expect(a.paymentDueAt, isNotNull);
      expect(AppointmentStatus.parse('IN_PROGRESS'), AppointmentStatus.inProgress);
      expect(AppointmentStatus.parse('FROM_THE_FUTURE'), AppointmentStatus.unknown);
      expect(StatusReason.parse('PAYMENT_NOT_MADE'), StatusReason.paymentNotMade);
      expect(NotificationKind.parse('APPOINTMENT_PAID'), NotificationKind.appointmentPaid);
    });

    test('an appointment without a price still reads', () {
      expect(Appointment.fromJson(appointmentJson()).price, isNull);
    });
  });

  group('Arrival and dependant identity endpoints', () {
    test('POST /appointments/{id}/arrival sends no body', () async {
      final backend = FakeBackend()
        ..json('POST /api/v1/appointments/a1/arrival', appointmentJson(status: 'CONFIRMED', mode: 'HOME_VISIT'));
      await AppointmentRepository(backend.apiClient()).recordArrival('a1');
      final r = backend.sent('POST', '/api/v1/appointments/a1/arrival').single;
      expect(r.body, isEmpty);
    });

    test('arrival outside the allowed window is a rule violation', () async {
      final backend = FakeBackend()..on('POST /api/v1/appointments/a1/arrival', (_) => problem(422));
      await expectLater(
        AppointmentRepository(backend.apiClient()).recordArrival('a1'),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.ruleViolation)),
      );
    });

    test('GET dependant identity returns the name and date, and 404 for anyone else', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/dependants/d1/identity', {
          'legalName': 'Neema Joseph',
          'dateOfBirth': '2019-04-02',
        })
        ..on('GET /api/v1/patients/me/dependants/d2/identity', (_) => problem(404));
      final repo = AccountRepository(backend.apiClient());
      final identity = await repo.dependantIdentity('d1');
      expect(identity.legalName, 'Neema Joseph');
      expect(identity.dateOfBirth, '2019-04-02');
      await expectLater(
        repo.dependantIdentity('d2'),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.notFound)),
      );
    });
  });

  group('Prescription endpoints', () {
    test('GET /patients/me/prescriptions reads a bare array and passes the filter', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/prescriptions', [prescriptionJson(), prescriptionJson(status: 'EXPIRED')]);
      final list = await PrescriptionRepository(backend.apiClient()).mine(status: PrescriptionStatus.active);
      expect(list, hasLength(2));
      final r = backend.sent('GET', '/api/v1/patients/me/prescriptions').single;
      expect(r.url.queryParameters['status'], 'ACTIVE');
    });

    test('GET /encounters/{id}/prescriptions reads items', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/encounters/e1/prescriptions', {
          'items': [prescriptionJson()],
        });
      final list = await PrescriptionRepository(backend.apiClient()).ofEncounter('e1');
      expect(list.single.items.single.medicine, 'Amoxicillin');
    });

    test('GET /prescriptions/{id}; an unknown route and status stay safe', () async {
      final json = prescriptionJson(status: 'NEW_STATUS');
      (json['items']! as List).first['route'] = 'TELEPATHY';
      final backend = FakeBackend()..json('GET /api/v1/prescriptions/rx1', json);
      final p = await PrescriptionRepository(backend.apiClient()).get('rx1');
      expect(p.status, PrescriptionStatus.unknown);
      expect(p.items.single.route, PrescriptionRoute.unknown);
    });

    test('issuing sends the key and the prescription, without patient, prescriber or facility ids', () async {
      final backend = FakeBackend()..json('POST /api/v1/encounters/e1/prescriptions', prescriptionJson(), status: 201);
      await PrescriptionRepository(backend.apiClient()).issue(
        encounterId: 'e1',
        items: [sampleItem()],
        validForDays: 30,
        confirmsNoControlledMedicine: true,
        idempotencyKey: 'rx-key-12345',
      );
      final r = backend.sent('POST', '/api/v1/encounters/e1/prescriptions').single;
      expect(r.headers['Idempotency-Key'], 'rx-key-12345');
      final body = jsonDecode(r.body) as Map<String, Object?>;
      expect(body.keys.toSet(), {'items', 'validForDays', 'confirmsNoControlledMedicine'});
      expect(body['confirmsNoControlledMedicine'], isTrue);
      final item = (body['items']! as List).single as Map<String, Object?>;
      expect(item.containsKey('strength'), isFalse, reason: 'blank optional fields are not sent');
      expect(item['route'], 'ORAL');
    });

    for (final entry in {
      403: FailureKind.forbidden,
      404: FailureKind.notFound,
      409: FailureKind.conflict,
      422: FailureKind.ruleViolation,
      429: FailureKind.rateLimited,
    }.entries) {
      test('${entry.key} on issuing becomes ${entry.value.name}', () async {
        final backend = FakeBackend()..on('POST /api/v1/encounters/e1/prescriptions', (_) => problem(entry.key));
        await expectLater(
          PrescriptionRepository(backend.apiClient()).issue(
            encounterId: 'e1',
            items: [sampleItem()],
            validForDays: 30,
            confirmsNoControlledMedicine: true,
            idempotencyKey: 'rx-key-12345',
          ),
          throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', entry.value)),
        );
      });
    }

    test('cancelling sends only the reason, and REPLACED can never be sent', () async {
      final backend = FakeBackend()
        ..json('POST /api/v1/prescriptions/rx1/cancellation', prescriptionJson(status: 'CANCELLED'));
      final repo = PrescriptionRepository(backend.apiClient());
      final p = await repo.cancel('rx1', reason: PrescriptionCancellationReason.enteredInError);
      expect(p.status, PrescriptionStatus.cancelled);
      expect(jsonDecode(backend.sent('POST', '/api/v1/prescriptions/rx1/cancellation').single.body), {
        'reason': 'ENTERED_IN_ERROR',
      });
      expect(() => repo.cancel('rx1', reason: PrescriptionCancellationReason.replaced), throwsArgumentError);
      expect(backend.sent('POST', '/api/v1/prescriptions/rx1/cancellation'), hasLength(1));
    });

    test('someone else cancelling is refused', () async {
      final backend = FakeBackend()..on('POST /api/v1/prescriptions/rx1/cancellation', (_) => problem(403));
      await expectLater(
        PrescriptionRepository(
          backend.apiClient(),
        ).cancel('rx1', reason: PrescriptionCancellationReason.clinicalChange),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.forbidden)),
      );
    });
  });

  group('Prescription screens', () {
    testWidgets('the patient list shows status, prescriber and medicine', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/patients/me/prescriptions', [prescriptionJson()]);
      await pumpScreen(tester, const PrescriptionsScreen(), backend);
      expect(find.text('By Dr Amina Mushi'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.textContaining('Amoxicillin'), findsOneWidget);
    });

    testWidgets('an empty list says so', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/patients/me/prescriptions', <Object>[]);
      await pumpScreen(tester, const PrescriptionsScreen(), backend);
      expect(find.text('No prescriptions yet'), findsOneWidget);
    });

    testWidgets('medicine text is drawn as plain text, never as markup', (tester) async {
      const hostile = '<script>alert(1)</script>';
      final backend = FakeBackend()..json('GET /api/v1/prescriptions/rx1', prescriptionJson(medicine: hostile));
      await pumpScreen(tester, const PrescriptionDetailScreen(prescriptionId: 'rx1'), backend);
      expect(find.textContaining(hostile), findsWidgets);
    });

    testWidgets('the patient never sees a cancel button', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/prescriptions/rx1', prescriptionJson());
      await pumpScreen(tester, const PrescriptionDetailScreen(prescriptionId: 'rx1'), backend);
      expect(find.text('Cancel prescription'), findsNothing);
    });

    testWidgets('the prescriber cancels with a chosen reason, and REPLACED is not offered', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/prescriptions/rx1', prescriptionJson())
        ..json('POST /api/v1/prescriptions/rx1/cancellation', prescriptionJson(status: 'CANCELLED'));
      await pumpScreen(tester, const PrescriptionDetailScreen(prescriptionId: 'rx1', asProvider: true), backend);
      await tester.ensureVisible(find.text('Cancel prescription'));
      await tester.tap(find.text('Cancel prescription'));
      await tester.pumpAndSettle();
      expect(find.text('Replaced by a new one'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)))
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Patient request'));
      await tester.pump();
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
      await tester.pumpAndSettle();
      expect(jsonDecode(backend.sent('POST', '/api/v1/prescriptions/rx1/cancellation').single.body), {
        'reason': 'PATIENT_REQUEST',
      });
    });

    testWidgets('the issue form sends nothing until it is valid and the attestation is ticked', (tester) async {
      final backend = FakeBackend()..json('POST /api/v1/encounters/e1/prescriptions', prescriptionJson(), status: 201);
      await pumpScreen(tester, const IssuePrescriptionScreen(encounterId: 'e1'), backend);
      await tester.ensureVisible(find.text('Sign and send'));
      await tester.tap(find.text('Sign and send'));
      await tester.pump();
      expect(find.text('This field is required'), findsWidgets);
      expect(backend.requests, isEmpty);
    });

    testWidgets('markup characters are refused before sending', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const IssuePrescriptionScreen(encounterId: 'e1'), backend);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '<b>x</b>');
      await tester.ensureVisible(find.text('Sign and send'));
      await tester.tap(find.text('Sign and send'));
      await tester.pump();
      expect(find.textContaining('Plain text only'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('out-of-range days are refused before sending', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const IssuePrescriptionScreen(encounterId: 'e1'), backend);
      await tester.enterText(find.byType(TextFormField).at(5), '91');
      await tester.ensureVisible(find.text('Sign and send'));
      await tester.tap(find.text('Sign and send'));
      await tester.pump();
      expect(find.text('Enter a number in the allowed range'), findsWidgets);
      expect(backend.requests, isEmpty);
    });

    testWidgets('a complete form is sent once with a key and the attestation', (tester) async {
      final backend = FakeBackend()..json('POST /api/v1/encounters/e1/prescriptions', prescriptionJson(), status: 201);
      await pumpScreen(tester, const IssuePrescriptionScreen(encounterId: 'e1'), backend);
      final f = find.byType(TextFormField);
      await tester.enterText(f.at(0), 'Amoxicillin');
      await tester.enterText(f.at(3), '1 capsule');
      await tester.enterText(f.at(4), 'three times a day');
      await tester.enterText(f.at(5), '7');
      await tester.enterText(f.at(6), '21');
      await tester.enterText(f.at(7), 'capsules');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('Sign and send'));
      await tester.tap(find.text('Sign and send'));
      await tester.pumpAndSettle();
      final r = backend.sent('POST', '/api/v1/encounters/e1/prescriptions').single;
      expect(keyPattern.hasMatch(r.headers['Idempotency-Key']!), isTrue);
      final body = jsonDecode(r.body) as Map<String, Object?>;
      expect(body['validForDays'], 30);
      expect(body['confirmsNoControlledMedicine'], isTrue);
    });

    testWidgets('a refused prescription shows a safe message', (tester) async {
      final backend = FakeBackend()..on('POST /api/v1/encounters/e1/prescriptions', (_) => problem(422));
      await pumpScreen(tester, const IssuePrescriptionScreen(encounterId: 'e1'), backend);
      final f = find.byType(TextFormField);
      await tester.enterText(f.at(0), 'Amoxicillin');
      await tester.enterText(f.at(3), '1 capsule');
      await tester.enterText(f.at(4), 'daily');
      await tester.enterText(f.at(5), '7');
      await tester.enterText(f.at(6), '21');
      await tester.enterText(f.at(7), 'capsules');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('Sign and send'));
      await tester.tap(find.text('Sign and send'));
      await tester.pumpAndSettle();
      expect(find.textContaining('was not accepted'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });
  });
}
