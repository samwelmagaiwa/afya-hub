import 'dart:convert';

import 'package:afya_hub/features/patient/appointments/presentation/appointment_details_screen.dart';
import 'package:afya_hub/features/patient/appointments/presentation/my_appointments_screen.dart';
import 'package:afya_hub/features/provider/consultations/presentation/encounter_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

void main() {
  group('My appointments', () {
    testWidgets('empty list says so', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/appointments', <Object>[]);
      await pumpScreen(tester, const MyAppointmentsScreen(), backend);
      expect(find.text('No appointments'), findsOneWidget);
    });

    testWidgets('lists upcoming appointments with their status', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments', [
          appointmentJson(),
          appointmentJson(id: 'a2', status: 'CANCELLED'),
        ]);
      await pumpScreen(tester, const MyAppointmentsScreen(), backend);
      expect(find.text('Dr Amina Mushi'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      await tester.tap(find.text('Cancelled'));
      await tester.pumpAndSettle();
      expect(find.text('Cancelled'), findsWidgets);
    });

    testWidgets('a server error shows a calm message, never the server text, and Retry loads again', (tester) async {
      var failing = true;
      final backend = FakeBackend()
        ..on('GET /api/v1/appointments', (_) => failing ? problem(500) : jsonResponse([appointmentJson()]));
      await pumpScreen(tester, const MyAppointmentsScreen(), backend);
      expect(find.textContaining('Something went wrong on our side'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
      failing = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Dr Amina Mushi'), findsOneWidget);
    });

    testWidgets('429 tells the person how long to wait', (tester) async {
      final backend = FakeBackend()..on('GET /api/v1/appointments', (_) => problem(429, headers: {'retry-after': '42'}));
      await pumpScreen(tester, const MyAppointmentsScreen(), backend);
      expect(find.textContaining('Wait 42 seconds'), findsOneWidget);
    });

    testWidgets('Swahili is the language of the screen when asked', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/appointments', <Object>[]);
      await pumpScreen(tester, const MyAppointmentsScreen(), backend, locale: const Locale('sw'));
      expect(find.text('Hakuna miadi'), findsOneWidget);
    });
  });

  group('Appointment details (patient)', () {
    testWidgets('shows the visit and offers cancel and reschedule', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/appointments/a1', appointmentJson());
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1'), backend);
      expect(find.text('Dr Amina Mushi'), findsOneWidget);
      expect(find.text('Mikocheni Clinic'), findsOneWidget);
      expect(find.text('Cancel appointment'), findsOneWidget);
      expect(find.text('Reschedule'), findsOneWidget);
      // The patient never checks themself in: the screen says staff do it.
      expect(find.textContaining('staff check you in'), findsOneWidget);
      expect(find.text('Check in'), findsNothing);
    });

    testWidgets('cancelling asks first, then calls the API once', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson())
        ..json('POST /api/v1/appointments/a1/cancel', appointmentJson(status: 'CANCELLED'));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1'), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel appointment'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/appointments/a1/cancel'), isEmpty, reason: 'nothing before confirming');
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Cancel appointment')));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/appointments/a1/cancel'), hasLength(1));
    });

    testWidgets('a late cancellation is explained before it is made', (tester) async {
      final soon = DateTime.now().toUtc().add(const Duration(minutes: 45));
      final backend = FakeBackend()..json('GET /api/v1/appointments/a1', appointmentJson(startsAt: soon));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1'), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel appointment'));
      await tester.pumpAndSettle();
      expect(find.textContaining('recorded as late'), findsOneWidget);
    });

    testWidgets('a completed visit offers no actions', (tester) async {
      final past = DateTime.now().toUtc().subtract(const Duration(days: 3));
      final backend = FakeBackend()..json('GET /api/v1/appointments/a1', appointmentJson(status: 'COMPLETED', startsAt: past));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1'), backend);
      expect(find.text('Cancel appointment'), findsNothing);
      expect(find.text('Reschedule'), findsNothing);
    });

    testWidgets('a home visit shows the address and the equipment, and keeps them off the facility line', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson(mode: 'HOME_VISIT', visitAddress: 'Plot 12, Mikocheni B', equipment: 'PROVIDER_SUPPLIED'));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1'), backend);
      expect(find.text('Plot 12, Mikocheni B'), findsOneWidget);
      expect(find.text('Equipment'), findsOneWidget);
      expect(find.text('Mikocheni, Dar es Salaam'), findsNothing);
    });

    testWidgets('not found shows a calm message', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'nope'), backend);
      expect(find.textContaining('could not find what you were looking for'), findsOneWidget);
    });
  });

  group('Appointment details (professional)', () {
    testWidgets('a pending request can be accepted, and only the decision is sent', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson(status: 'PENDING_PROVIDER'))
        ..json('POST /api/v1/appointments/a1/decision', appointmentJson());
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1', asProvider: true), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
      await tester.pumpAndSettle();
      final request = backend.sent('POST', '/api/v1/appointments/a1/decision').single;
      expect(jsonDecode(request.body), {'decision': 'ACCEPT'});
    });

    testWidgets('declining asks first', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson(status: 'PENDING_PROVIDER'))
        ..json('POST /api/v1/appointments/a1/decision', appointmentJson(status: 'CANCELLED'));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1', asProvider: true), backend);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Decline'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/appointments/a1/decision'), isEmpty);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Decline')));
      await tester.pumpAndSettle();
      expect(jsonDecode(backend.sent('POST', '/api/v1/appointments/a1/decision').single.body), {'decision': 'DECLINE'});
    });

    testWidgets('a decision that conflicts shows the specific message', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/appointments/a1', appointmentJson(status: 'PENDING_PROVIDER'))
        ..on('POST /api/v1/appointments/a1/decision', (_) => problem(409));
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1', asProvider: true), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already decided or has expired'), findsOneWidget);
    });

    testWidgets('the professional sees the patient reference, not a patient name', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/appointments/a1', appointmentJson());
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1', asProvider: true), backend);
      expect(find.text('Patient reference: PTZ-ABCDE-FGHJK'), findsOneWidget);
    });

    testWidgets('a consultation that was left can be continued', (tester) async {
      var status = 'CONFIRMED';
      final consultation = {
        'id': 'e1',
        'appointmentId': 'a1',
        'status': 'IN_PROGRESS',
        'startedAt': '2026-12-20T08:00:00Z',
        'family': 'CONSULTATION',
        'mode': 'FACILITY',
        'providerName': 'Dr Amina Mushi',
        'facilityId': 'f1',
        'subject': {'publicId': 'PTZ-ABCDE-FGHJK'},
      };
      final backend = FakeBackend()
        ..on('GET /api/v1/appointments/a1', (_) => jsonResponse(appointmentJson(status: status)))
        ..on('POST /api/v1/appointments/a1/encounter', (_) {
          status = 'IN_PROGRESS';
          return jsonResponse(consultation);
        })
        ..json('GET /api/v1/encounters/e1', consultation)
        ..json('GET /api/v1/encounters/e1/records', {'items': <Object>[]})
        ..json('GET /api/v1/encounters/e1/nursing-procedures', {'items': <Object>[]});
      await pumpScreen(tester, const AppointmentDetailsScreen(appointmentId: 'a1', asProvider: true), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Start consultation'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Start consultation'), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Continue consultation'));
      await tester.pumpAndSettle();

      expect(find.byType(EncounterScreen), findsOneWidget);
      expect(backend.sent('POST', '/api/v1/appointments/a1/encounter'), hasLength(2));
    });
  });
}
