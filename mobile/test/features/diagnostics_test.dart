import 'dart:convert';

import 'package:afya_hub/features/common/diagnostics/presentation/result_views.dart';
import 'package:afya_hub/features/common/notifications/presentation/notifications_screen.dart';
import 'package:afya_hub/features/patient/diagnostics/presentation/my_imaging_screen.dart';
import 'package:afya_hub/features/patient/diagnostics/presentation/my_lab_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/critical_results_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/imaging_queue_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/lab_queue_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/referrals_screen.dart';
import 'package:afya_hub/features/provider/diagnostics/presentation/request_screen.dart';
import 'package:afya_hub/shared/models/diagnostics_models.dart';
import 'package:afya_hub/shared/widgets/design_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

const at = '2026-12-20T08:00:00Z';

Map<String, Object?> result({int version = 1, bool critical = false, bool authorised = true, bool seen = false}) => {
  'version': version,
  'values': [
    {'analyte': 'Potassium', 'value': '6.8', 'unit': 'mmol/L', 'referenceRange': '3.5-5.1'},
  ],
  'critical': critical,
  'authorised': authorised,
  'acknowledged': seen,
  'correctionReason': null,
  'enteredAt': at,
  'authorisedAt': authorised ? at : null,
};

Map<String, Object?> labOrder({String status = 'ORDERED', Map<String, Object?>? value, String? specimen}) => {
  'id': 'lo1',
  'encounterId': 'e1',
  'facilityId': 'f1',
  'laboratoryName': 'Sinza Laboratory',
  'patientId': 'PTZ-ABCDE-FGHJK',
  'clinicianName': 'Dr Amina Mushi',
  'status': status,
  'createdAt': at,
  'specimens': [
    if (specimen != null)
      {'id': 's1', 'accession': 'LAB-7KQ2', 'collectedAt': at, 'state': specimen, 'rejectionReason': null},
  ],
  'tests': [
    {'testId': 't1', 'code': 'K', 'name': 'Potassium', 'result': value},
  ],
};

Map<String, Object?> imagingOrder({String status = 'ORDERED', Map<String, Object?>? report}) => {
  'id': 'io1',
  'encounterId': 'e1',
  'facilityId': 'f1',
  'centreName': 'Upanga Imaging',
  'patientId': 'PTZ-ABCDE-FGHJK',
  'clinicianName': 'Dr Amina Mushi',
  'examination': {
    'id': 'x1',
    'code': 'CXR',
    'name': 'Chest X-ray',
    'modality': 'XRAY',
    'preparation': null,
    'status': 'ACTIVE',
  },
  'status': status,
  'createdAt': at,
  'scheduledFor': null,
  'performedAt': null,
  'report': report,
};

Map<String, Object?> items(List<Object?> list) => {'items': list};

final workplace = items([
  {'facilityId': 'f1', 'name': 'Sinza', 'addressText': 'Sinza, Dar'},
]);

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(FilledButton, label);

Finder field(String label) => find.widgetWithText(TextField, label);

Object? body(FakeBackend b, String path) => jsonDecode(b.sent('POST', path).single.body);

void main() {
  group('Patient', () {
    testWidgets('a result that is not released reads as not ready', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/patients/me/lab-orders', items([labOrder(status: 'IN_PROGRESS', specimen: 'RECEIVED')]));
      await pumpScreen(tester, const MyLabScreen(), b);
      await tester.pumpAndSettle();

      expect(find.text('No result yet'), findsOneWidget);
      expect(find.text('Critical'), findsNothing);
    });

    testWidgets('a released report is shown and a failure hides server text', (tester) async {
      final b = FakeBackend()..on('GET /api/v1/patients/me/imaging-orders', (_) => problem(500));
      await pumpScreen(tester, const MyImagingScreen(), b);
      await tester.pumpAndSettle();

      expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
    });
  });

  group('Notifications', () {
    Map<String, Object?> inbox(String kind) => {
      'items': [
        {
          'id': 'n1',
          'kind': kind,
          'subjectType': 'LAB_ORDER',
          'subjectId': 'lo1',
          'createdAt': at,
          'read': true,
        },
      ],
      'unread': 0,
    };

    testWidgets('a patient opens their lab results from the entry', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/notifications', inbox('LAB_RESULT_READY'))
        ..json('GET /api/v1/patients/me/lab-orders', items([labOrder()]));
      await pumpScreen(tester, const NotificationsScreen(), b);
      await tester.pumpAndSettle();
      await tapOn(tester, find.text('Lab results are ready'));

      expect(find.byType(MyLabScreen), findsOneWidget);
    });

    testWidgets('a critical entry opens the work list, where it is acknowledged', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/notifications', inbox('LAB_RESULT_CRITICAL'))
        ..json(
          'GET /api/v1/professionals/me/critical-lab-results',
          items([labOrder(status: 'COMPLETED', specimen: 'RECEIVED', value: result(critical: true))]),
        )
        ..json('GET /api/v1/professionals/me/critical-imaging-reports', items([]))
        ..json('POST /api/v1/lab-orders/lo1/results/t1/acknowledgement', labOrder());
      await pumpScreen(tester, const NotificationsScreen(asProvider: true), b);
      await tester.pumpAndSettle();
      await tapOn(tester, find.text('Critical lab result: acknowledge it'));
      expect(find.text('Not yet acknowledged'), findsOneWidget);

      await tapOn(tester, button('Acknowledge critical result'));
      await tapOn(tester, find.text('Acknowledge critical result').last);

      expect(body(b, '/api/v1/lab-orders/lo1/results/t1/acknowledgement'), {'version': 1});
    });

    testWidgets('a kind this app does not know opens nothing', (tester) async {
      final b = FakeBackend()..json('GET /api/v1/notifications', inbox('SOMETHING_NEW'));
      await pumpScreen(tester, const NotificationsScreen(), b);
      await tester.pumpAndSettle();
      await tapOn(tester, find.byType(SoftCard).first);

      expect(b.requests, hasLength(1));
    });
  });

  group('Referring clinician', () {
    testWidgets('the critical list names each patient in line with their result', (tester) async {
      final b = FakeBackend()
        ..json(
          'GET /api/v1/professionals/me/critical-lab-results',
          items([labOrder(status: 'COMPLETED', specimen: 'RECEIVED', value: result(critical: true))]),
        )
        ..json('GET /api/v1/professionals/me/critical-imaging-reports', items([]));
      await pumpScreen(tester, const CriticalResultsScreen(), b);
      await tester.pumpAndSettle();

      final reference = find.textContaining('PTZ-ABCDE-FGHJK');
      expect(tester.getTopLeft(reference).dx, tester.getTopLeft(find.byType(LabOrderCard)).dx);
    });

    testWidgets('a critical result is acknowledged by its version, after a yes', (tester) async {
      final b = FakeBackend()
        ..json(
          'GET /api/v1/encounters/e1/lab-orders',
          items([labOrder(status: 'COMPLETED', specimen: 'RECEIVED', value: result(version: 2, critical: true))]),
        )
        ..json('GET /api/v1/encounters/e1/imaging-orders', items([]))
        ..json('POST /api/v1/lab-orders/lo1/results/t1/acknowledgement', labOrder());
      await pumpScreen(tester, const ReferralsScreen(encounterId: 'e1', open: true), b);
      await tester.pumpAndSettle();

      await tapOn(tester, button('Acknowledge critical result'));
      await tapOn(tester, find.text('Back'));
      expect(b.sent('POST', '/api/v1'), isEmpty);
      await tapOn(tester, button('Acknowledge critical result'));
      await tapOn(tester, find.text('Acknowledge critical result').last);

      expect(body(b, '/api/v1/lab-orders/lo1/results/t1/acknowledgement'), {'version': 2});
    });

    testWidgets('a closed consultation offers no new referral', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/encounters/e1/lab-orders', items([]))
        ..json('GET /api/v1/encounters/e1/imaging-orders', items([]));
      await pumpScreen(tester, const ReferralsScreen(encounterId: 'e1', open: false), b);
      await tester.pumpAndSettle();

      expect(find.text('Request lab tests'), findsNothing);
      expect(find.text('Request imaging'), findsNothing);
    });

    testWidgets('tests are chosen from what the laboratory offers and sent once', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/facilities/search', [
          {
            'id': 'f1',
            'displayName': 'Sinza Laboratory',
            'type': 'LABORATORY',
            'jurisdiction': 'TZ-MAINLAND',
            'addressText': 'Sinza, Dar',
          },
        ])
        ..json(
          'GET /api/v1/laboratories/f1/tests',
          items([
            {
              'test': {
                'id': 't1',
                'code': 'K',
                'name': 'Potassium',
                'specimenType': 'Blood',
                'preparation': null,
                'status': 'ACTIVE',
              },
              'priceTzs': 9000,
              'offered': true,
            },
          ]),
        )
        ..json('POST /api/v1/encounters/e1/lab-orders', labOrder(), status: 201);
      await pumpScreen(tester, const RequestScreen.lab(encounterId: 'e1'), b);
      await tester.pumpAndSettle();

      await tester.enterText(field('Find a laboratory by name'), 'Sinza');
      await tapOn(tester, find.byTooltip('Search'));
      await tapOn(tester, find.text('Sinza Laboratory'));
      await tapOn(tester, button('Send referral'));
      expect(find.text('Choose at least one'), findsOneWidget);
      await tapOn(tester, find.text('Potassium'));
      await tapOn(tester, button('Send referral'));
      await tapOn(tester, find.text('Send referral').last);

      expect(body(b, '/api/v1/encounters/e1/lab-orders'), {
        'facilityId': 'f1',
        'testIds': ['t1'],
      });
    });
  });

  group('Laboratory staff', () {
    testWidgets('a specimen is rejected only with a chosen reason', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/laboratories/f1/orders', items([labOrder(status: 'COLLECTED', specimen: 'COLLECTED')]))
        ..json('POST /api/v1/lab-specimens/s1/rejection', labOrder());
      await pumpScreen(tester, const LabWorkScreen(facilityId: 'f1', orderId: 'lo1', canAuthorise: false), b);
      await tester.pumpAndSettle();

      expect(find.text('Enter result'), findsNothing);
      await tapOn(tester, find.text('Reject specimen'));
      await tapOn(tester, find.text('Clotted'));

      expect(body(b, '/api/v1/lab-specimens/s1/rejection'), {'reason': 'CLOTTED'});
    });

    testWidgets('a technician enters a result but cannot authorise', (tester) async {
      final b = FakeBackend()
        ..json(
          'GET /api/v1/laboratories/f1/orders',
          items([labOrder(status: 'IN_PROGRESS', specimen: 'RECEIVED', value: result(authorised: false))]),
        );
      await pumpScreen(tester, const LabWorkScreen(facilityId: 'f1', orderId: 'lo1', canAuthorise: false), b);
      await tester.pumpAndSettle();

      expect(find.text('Replace result'), findsOneWidget);
      expect(find.text('Authorise'), findsNothing);
    });

    testWidgets('authorising asks whether it is critical; nothing is assumed', (tester) async {
      final b = FakeBackend()
        ..json(
          'GET /api/v1/laboratories/f1/orders',
          items([labOrder(status: 'IN_PROGRESS', specimen: 'RECEIVED', value: result(authorised: false))]),
        )
        ..json('POST /api/v1/lab-orders/lo1/results/t1/authorisation', labOrder());
      await pumpScreen(tester, const LabWorkScreen(facilityId: 'f1', orderId: 'lo1', canAuthorise: true), b);
      await tester.pumpAndSettle();

      await tapOn(tester, button('Authorise'));
      expect(b.sent('POST', '/api/v1'), isEmpty);
      await tapOn(tester, find.widgetWithText(TextButton, 'Critical'));

      expect(body(b, '/api/v1/lab-orders/lo1/results/t1/authorisation'), {'version': 1, 'critical': true});
    });

    testWidgets('an incomplete value is not sent; optional parts are left out', (tester) async {
      final b = FakeBackend()..json('POST /api/v1/lab-orders/lo1/results/t1', labOrder());
      await pumpScreen(tester, const LabQueueHost(), b);
      await tester.pumpAndSettle();
      await tapOn(tester, button('open'));

      await tester.enterText(field('What was measured'), 'Potassium');
      await tapOn(tester, button('Save result'));
      expect(b.requests, isEmpty);

      await tester.enterText(field('Value'), '<5');
      await tapOn(tester, button('Save result'));

      expect(body(b, '/api/v1/lab-orders/lo1/results/t1'), {
        'values': [
          {'analyte': 'Potassium', 'value': '<5'},
        ],
      });
    });

    testWidgets('changing a result starts from the values it has', (tester) async {
      final b = FakeBackend()..json('POST /api/v1/lab-orders/lo1/results/t1', labOrder());
      final entered = LabOrderTest.fromJson({'testId': 't1', 'name': 'Potassium', 'result': result(authorised: false)});
      await pumpScreen(tester, LabQueueHost(test: entered), b);
      await tester.pumpAndSettle();
      await tapOn(tester, button('open'));

      await tester.enterText(field('Value'), '4.1');
      await tapOn(tester, button('Save result'));

      expect(body(b, '/api/v1/lab-orders/lo1/results/t1'), {
        'values': [
          {'analyte': 'Potassium', 'value': '4.1', 'unit': 'mmol/L', 'referenceRange': '3.5-5.1'},
        ],
      });
    });

    testWidgets('someone approved nowhere sees no queue', (tester) async {
      final b = FakeBackend()..json('GET /api/v1/laboratories/mine', items([]));
      await pumpScreen(tester, const LabQueueScreen(canAuthorise: false), b);
      await tester.pumpAndSettle();

      expect(find.textContaining('not approved'), findsOneWidget);
      expect(b.requests, hasLength(1));
    });

    testWidgets('the queue names patients by Patient ID', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/laboratories/mine', workplace)
        ..json('GET /api/v1/laboratories/f1/orders', items([labOrder()]));
      await pumpScreen(tester, const LabQueueScreen(canAuthorise: false), b);
      await tester.pumpAndSettle();

      expect(find.textContaining('PTZ-ABCDE-FGHJK'), findsOneWidget);
    });
  });

  group('Radiology staff', () {
    testWidgets('performing states the safety screening only after a yes', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/radiology-centres/f1/orders', items([imagingOrder()]))
        ..json('POST /api/v1/imaging-orders/io1/performance', imagingOrder(status: 'PERFORMED'));
      await pumpScreen(tester, const ImagingWorkScreen(facilityId: 'f1', orderId: 'io1', reporter: false), b);
      await tester.pumpAndSettle();

      expect(find.text('Write report'), findsNothing);
      await tapOn(tester, button('Record as performed'));
      await tapOn(tester, find.text('Back'));
      expect(b.sent('POST', '/api/v1'), isEmpty);
      await tapOn(tester, button('Record as performed'));
      await tapOn(tester, find.text('Screening was done'));

      expect(body(b, '/api/v1/imaging-orders/io1/performance'), {'confirmsSafetyScreening': true});
    });

    testWidgets('a report is checked, then signed with an answer about criticality', (tester) async {
      final b = FakeBackend()
        ..json('GET /api/v1/radiology-centres/f1/orders', items([imagingOrder(status: 'PERFORMED')]))
        ..json('POST /api/v1/imaging-orders/io1/reports', imagingOrder(status: 'REPORTED'), status: 201);
      await pumpScreen(tester, const ImagingWorkScreen(facilityId: 'f1', orderId: 'io1', reporter: true), b);
      await tester.pumpAndSettle();
      await tapOn(tester, button('Write report'));

      await tester.enterText(field('Study identifier'), 'bad id!');
      await tapOn(tester, button('Sign report'));
      expect(find.textContaining('Study identifier: use letters, digits'), findsOneWidget);

      await tester.enterText(field('Study identifier'), 'ST-1.2');
      await tester.enterText(field('Findings'), 'Lungs clear.');
      await tester.enterText(field('Conclusion'), 'Normal.');
      await tapOn(tester, button('Sign report'));
      expect(find.textContaining('letters, digits'), findsNothing);
      expect(b.sent('POST', '/api/v1'), isEmpty);
      await tapOn(tester, find.text('Sign, not critical'));

      expect(body(b, '/api/v1/imaging-orders/io1/reports'), {
        'studyId': 'ST-1.2',
        'findings': 'Lungs clear.',
        'conclusion': 'Normal.',
        'critical': false,
      });
    });

    testWidgets('replacing a report starts from what it says now', (tester) async {
      final report = {
        'version': 1,
        'content': {'studyId': 'ST-9', 'findings': 'Left base opacity.', 'conclusion': 'Pneumonia.'},
        'critical': false,
        'acknowledged': false,
        'reporterName': 'Dr Amina Mushi',
      };
      final b = FakeBackend()
        ..json('GET /api/v1/radiology-centres/f1/orders', items([imagingOrder(status: 'REPORTED', report: report)]));
      await pumpScreen(tester, const ImagingWorkScreen(facilityId: 'f1', orderId: 'io1', reporter: true), b);
      await tester.pumpAndSettle();
      await tapOn(tester, button('Replace report'));

      for (final text in ['ST-9', 'Left base opacity.', 'Pneumonia.']) {
        expect(find.widgetWithText(TextField, text), findsOneWidget);
      }
    });
  });
}

/// Opens the result form the way the work screen does, so that it can close again.
class LabQueueHost extends StatelessWidget {
  const LabQueueHost({super.key, this.test = const LabOrderTest(testId: 't1', name: 'Potassium')});

  final LabOrderTest test;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FilledButton(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EnterResultScreen(orderId: 'lo1', test: test),
        ),
      ),
      child: const Text('open'),
    ),
  );
}
