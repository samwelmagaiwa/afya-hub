import 'dart:convert';

import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/features/patient/consultations/presentation/visit_detail_screen.dart';
import 'package:afya_hub/features/patient/consultations/presentation/visit_history_screen.dart';
import 'package:afya_hub/features/patient/nursing_services/presentation/nursing_catalogue_screen.dart';
import 'package:afya_hub/features/provider/consultations/presentation/encounter_screen.dart';
import 'package:afya_hub/features/provider/consultations/presentation/record_procedure_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/referrals_screen.dart';
import 'package:afya_hub/features/provider/shell/presentation/provider_shell.dart';
import 'package:afya_hub/shared/models/account_models.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/clinical_models.dart';
import 'package:afya_hub/shared/models/registration_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Map<String, Object?> encounterJson({String status = 'IN_PROGRESS', String family = 'CONSULTATION'}) => {
      'id': 'e1',
      'appointmentId': 'a1',
      'status': status,
      'startedAt': DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String(),
      'family': family,
      'mode': 'FACILITY',
      'providerName': 'Dr Amina Mushi',
      'facilityId': 'f1',
      'subject': {'publicId': 'PTZ-ABCDE-FGHJK'},
    };

Map<String, Object?> recordJson({String body = 'BP 120/80', String? amends}) => {
      'id': 'r1',
      'type': 'NOTE',
      'body': body,
      'authorName': 'Dr Amina Mushi',
      'amendsRecordId': amends,
      'signedAt': DateTime.now().toUtc().toIso8601String(),
    };

FakeBackend visitBackend({String status = 'COMPLETED', List<Object> records = const [], List<Object> procedures = const [], String family = 'CONSULTATION'}) =>
    FakeBackend()
      ..json('GET /api/v1/encounters/e1', encounterJson(status: status, family: family))
      ..json('GET /api/v1/encounters/e1/records', {'items': records})
      ..json('GET /api/v1/encounters/e1/nursing-procedures', {'items': procedures});

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

AccountContext signedInAs(Profession profession) => AccountContext(
      account: const UserAccount(id: 'u1', active: true, roles: []),
      professional: Professional(
        id: 'p1',
        profession: profession,
        jurisdiction: Jurisdiction.mainland,
        displayName: 'Dr Amina Mushi',
        status: ProfessionalStatus.verified,
        registrationNumberMasked: '***1234',
        bookable: true,
        statusLabel: 'Verified',
      ),
    );

Map<String, Object?> procedureJson({bool prescription = false, bool patientItems = false}) => {
      'code': 'WOUND_DRESSING',
      'version': 1,
      'name': 'Wound dressing',
      'summary': 'Clean and dress a minor wound.',
      'expectedMinutes': 20,
      'requiresPrescription': prescription,
      'requiresReferral': false,
      'items': [
        if (patientItems) {'name': 'Dressing pack', 'kind': 'CONSUMABLE', 'responsible': 'PATIENT'},
      ],
    };

void main() {
  group('Visit history and detail (patient)', () {
    testWidgets('empty history says so', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/patients/me/encounters', <Object>[]);
      await pumpScreen(tester, const VisitHistoryScreen(), backend);
      expect(find.text('No visits'), findsOneWidget);
    });

    testWidgets('lists visits', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/patients/me/encounters', [encounterJson(status: 'COMPLETED')]);
      await pumpScreen(tester, const VisitHistoryScreen(), backend);
      expect(find.text('Dr Amina Mushi'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
    });

    testWidgets('a record is drawn as plain text, never as markup', (tester) async {
      const hostile = '<b>bold</b> <script>alert(1)</script> <img src=x onerror=alert(1)>';
      final backend = visitBackend(records: [recordJson(body: hostile)]);
      await pumpScreen(tester, const VisitDetailScreen(encounterId: 'e1'), backend);
      expect(find.text(hostile), findsOneWidget);
      expect(find.byType(RichText).evaluate().where((e) => (e.widget as RichText).text.toPlainText().contains('<script>')).isNotEmpty, isTrue);
    });

    testWidgets('an amending record is marked, and procedures are listed', (tester) async {
      final backend = visitBackend(
        records: [recordJson(amends: 'r0')],
        procedures: [
          {
            'id': 'p1',
            'procedureCode': 'WOUND_DRESSING',
            'procedureVersion': 1,
            'outcome': 'DECLINED',
            'note': 'Patient said no',
            'authorName': 'Nurse Neema',
            'signedAt': DateTime.now().toUtc().toIso8601String(),
          }
        ],
      );
      await pumpScreen(tester, const VisitDetailScreen(encounterId: 'e1'), backend);
      expect(find.text('Amends'), findsOneWidget);
      expect(find.text('Patient said no'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
    });

    testWidgets('a forbidden visit shows a calm message', (tester) async {
      final backend = FakeBackend()..on('GET /api/v1/encounters/e1', (_) => problem(403));
      await pumpScreen(tester, const VisitDetailScreen(encounterId: 'e1'), backend);
      expect(find.textContaining('not allowed'), findsOneWidget);
    });
  });

  group('Provider area', () {
    testWidgets('a doctor finds critical results under Tools', (tester) async {
      await pumpScreen(tester, ProviderShell(context: signedInAs(Profession.medicalPractitioner)), FakeBackend());
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Tools'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Tools'), findsOneWidget);
      expect(find.text('Critical results'), findsOneWidget);
    });
  });

  group('Visit detail (professional): the way back to tests', () {
    Future<void> open(
      WidgetTester tester,
      FakeBackend backend, {
      Profession profession = Profession.medicalPractitioner,
      bool asProvider = true,
    }) async {
      backend
        ..json('GET /api/v1/encounters/e1/prescriptions', {'items': <Object>[]})
        ..json('GET /api/v1/encounters/e1/lab-orders', {'items': <Object>[]})
        ..json('GET /api/v1/encounters/e1/imaging-orders', {'items': <Object>[]});
      await pumpScreen(
        tester,
        VisitDetailScreen(encounterId: 'e1', asProvider: asProvider),
        backend,
        overrides: [accountContextProvider.overrideWith((ref) async => signedInAs(profession))],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a doctor reaches the tests of a finished visit, without new referrals', (tester) async {
      await open(tester, visitBackend());
      await tester.tap(find.text('Tests and imaging'));
      await tester.pumpAndSettle();

      expect(find.byType(ReferralsScreen), findsOneWidget);
      expect(find.text('Request lab tests'), findsNothing);
    });

    testWidgets('a visit still in progress allows new referrals', (tester) async {
      await open(tester, visitBackend(status: 'IN_PROGRESS'), profession: Profession.dentist);
      await tester.tap(find.text('Tests and imaging'));
      await tester.pumpAndSettle();

      expect(find.text('Request lab tests'), findsOneWidget);
    });

    testWidgets('it is not offered to the patient, to a nurse or on a nursing visit', (tester) async {
      await open(tester, visitBackend(), asProvider: false);
      expect(find.text('Tests and imaging'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await open(tester, visitBackend(), profession: Profession.nurse);
      expect(find.text('Tests and imaging'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await open(tester, visitBackend(family: 'NURSING'));
      expect(find.text('Tests and imaging'), findsNothing);
    });
  });

  group('Nursing catalogue', () {
    testWidgets('an empty catalogue is a normal state', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/nursing/procedures', <Object>[]);
      await pumpScreen(tester, const NursingCatalogueScreen(), backend);
      expect(find.text('No procedures yet'), findsOneWidget);
    });

    testWidgets('lists procedures and opens one, with no price', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/nursing/procedures', [procedureJson(prescription: true, patientItems: true)]);
      await pumpScreen(tester, const NursingCatalogueScreen(), backend);
      await tester.tap(find.text('Wound dressing'));
      await tester.pumpAndSettle();
      expect(find.text('Needs a prescription'), findsOneWidget);
      expect(find.text('Patient brings some items'), findsOneWidget);
      expect(find.textContaining('TZS'), findsNothing);
    });
  });

  group('Consultation (professional)', () {
    testWidgets('writing a record sends the type, the text and an Idempotency-Key, and not who is writing', (tester) async {
      final backend = visitBackend(status: 'IN_PROGRESS')..json('POST /api/v1/encounters/e1/records', recordJson());
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), backend);
      await tester.tap(find.text('Write a record'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'BP 120/80');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pumpAndSettle();
      final request = backend.sent('POST', '/api/v1/encounters/e1/records').single;
      expect(jsonDecode(request.body), {'type': 'NOTE', 'body': 'BP 120/80'});
      expect(request.headers['Idempotency-Key'], matches(keyPattern));
    });

    testWidgets('an empty record is refused before anything is sent', (tester) async {
      final backend = visitBackend(status: 'IN_PROGRESS');
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), backend);
      await tester.tap(find.text('Write a record'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pump();
      expect(find.textContaining('between 1 and 4000'), findsOneWidget);
      expect(backend.sent('POST', '/api/v1/encounters/e1/records'), isEmpty);
    });

    testWidgets('amending a record names the record it corrects', (tester) async {
      final backend = visitBackend(status: 'COMPLETED', records: [recordJson()])..json('POST /api/v1/encounters/e1/records', recordJson(amends: 'r1'));
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), backend);
      expect(find.textContaining('only add amending records'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Amend'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Correction');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pumpAndSettle();
      final body = jsonDecode(backend.sent('POST', '/api/v1/encounters/e1/records').single.body) as Map<String, dynamic>;
      expect(body['amendsRecordId'], 'r1');
    });

    testWidgets('a rule violation on a record shows the specific message', (tester) async {
      final backend = visitBackend(status: 'IN_PROGRESS')..on('POST /api/v1/encounters/e1/records', (_) => problem(422));
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), backend);
      await tester.tap(find.text('Write a record'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '<b>x</b>');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Avoid HTML tags'), findsOneWidget);
    });

    testWidgets('completing asks first', (tester) async {
      final backend = visitBackend(status: 'IN_PROGRESS')..json('POST /api/v1/encounters/e1/completion', encounterJson(status: 'COMPLETED'));
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Complete consultation'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/encounters/e1/completion'), isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Complete'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/encounters/e1/completion'), hasLength(1));
    });

    testWidgets('nursing procedures are only offered in a nursing consultation', (tester) async {
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), visitBackend(status: 'IN_PROGRESS'));
      expect(find.text('Record a procedure'), findsNothing);
      await pumpScreen(tester, const EncounterScreen(encounterId: 'e1'), visitBackend(status: 'IN_PROGRESS', family: 'NURSING'));
      expect(find.text('Record a procedure'), findsOneWidget);
    });
  });

  group('Record a nursing procedure', () {
    FakeBackend backend() => FakeBackend()
      ..json('GET /api/v1/nursing/procedures', [procedureJson(prescription: true, patientItems: true)])
      ..json('POST /api/v1/encounters/e1/nursing-procedures', {
        'id': 'p1',
        'procedureCode': 'WOUND_DRESSING',
        'procedureVersion': 1,
        'outcome': 'PERFORMED',
        'note': '',
        'authorName': 'Nurse Neema',
        'signedAt': DateTime.now().toUtc().toIso8601String(),
      });

    Future<void> choose(WidgetTester tester) async {
      await tester.tap(find.byType(DropdownButtonFormField<NursingProcedure>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wound dressing').last);
      await tester.pumpAndSettle();
    }

    testWidgets('performed needs every check that applies before anything is sent', (tester) async {
      final b = backend();
      await pumpScreen(tester, const RecordProcedureScreen(encounterId: 'e1'), b);
      await choose(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pump();
      expect(find.textContaining('Confirm every check'), findsOneWidget);
      expect(b.sent('POST', '/api/v1/encounters/e1/nursing-procedures'), isEmpty);
    });

    testWidgets('with every check ticked the record is sent with a key and the checks', (tester) async {
      final b = backend();
      await pumpScreen(tester, const RecordProcedureScreen(encounterId: 'e1'), b);
      await choose(tester);
      for (final box in find.byType(CheckboxListTile).evaluate().toList()) {
        await tester.ensureVisible(find.byWidget(box.widget));
        await tester.tap(find.byWidget(box.widget));
      }
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pumpAndSettle();
      final request = b.sent('POST', '/api/v1/encounters/e1/nursing-procedures').single;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['procedureCode'], 'WOUND_DRESSING');
      expect(body['outcome'], 'PERFORMED');
      expect(body['prescriptionVerified'], true);
      expect(body['patientItemsVerified'], true);
      expect(request.headers['Idempotency-Key'], matches(keyPattern));
    });

    testWidgets('declining needs a reason', (tester) async {
      final b = backend();
      await pumpScreen(tester, const RecordProcedureScreen(encounterId: 'e1'), b);
      await choose(tester);
      await tester.tap(find.text('Declined'));
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign'));
      await tester.pump();
      expect(find.text('Write the reason.'), findsOneWidget);
      expect(b.sent('POST', '/api/v1/encounters/e1/nursing-procedures'), isEmpty);
    });

    testWidgets('an empty catalogue explains itself', (tester) async {
      final b = FakeBackend()..json('GET /api/v1/nursing/procedures', <Object>[]);
      await pumpScreen(tester, const RecordProcedureScreen(encounterId: 'e1'), b);
      expect(find.text('No procedures yet'), findsOneWidget);
    });
  });
}
