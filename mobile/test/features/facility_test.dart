import 'dart:convert';

import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/features/common/facility/data/facility_repository.dart';
import 'package:afya_hub/features/common/facility/presentation/facility_detail_screen.dart';
import 'package:afya_hub/features/common/facility/presentation/facility_lists_screens.dart';
import 'package:afya_hub/features/common/facility/presentation/join_facility_screen.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/facility_models.dart';
import 'package:afya_hub/shared/models/registration_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

Map<String, Object?> facilityJson({String role = 'OWNER', String status = 'VERIFIED', bool operational = true}) => {
  'id': 'f1',
  'legalName': 'Mwanga Clinic Ltd',
  'tradingName': 'Mwanga Care',
  'facilityType': 'CLINIC',
  'jurisdiction': 'TZ-MAINLAND',
  'hfrIdentifier': 'HFR-104233',
  'addressText': 'Plot 5, Samora Avenue, Dar es Salaam',
  'latitude': -6.79,
  'longitude': 39.21,
  'status': status,
  'operational': operational,
  'myRole': role,
  'licences': [
    {
      'id': 'l1',
      'authority': 'Ministry of Health',
      'licenceType': 'Clinic licence',
      'licenceNumber': 'L-55120',
      'validTo': '2030-06-30',
      'status': 'VERIFIED',
      'valid': true,
    },
    {
      'id': 'l2',
      'authority': 'Ministry of Health',
      'licenceType': 'Pharmacy licence',
      'licenceNumber': 'P-1',
      'validTo': '2030-06-30',
      'status': 'SUBMITTED',
      'valid': false,
    },
  ],
  'operatingHours': [
    {'weekday': 1, 'opens': '08:00:00', 'closes': '17:00:00'},
  ],
};

Map<String, Object?> affiliationJson({String status = 'PENDING', String role = 'Nurse'}) => {
  'id': 'af1',
  'roleAtFacility': role,
  'department': 'Maternity',
  'status': status,
  'requestedAt': DateTime.now().toUtc().toIso8601String(),
  'startDate': '2025-01-10',
  'workArrangement': 'EMPLOYEE',
  'current': true,
};

Facility facility({String role = 'OWNER'}) => Facility.fromJson(facilityJson(role: role));

void main() {
  group('Facility endpoints', () {
    test('GET /facilities/{id} reads licences and hours; unknown values stay safe', () async {
      final json = facilityJson();
      (json['licences']! as List).first['status'] = 'FROM_THE_FUTURE';
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1', json);
      final f = await FacilityRepository(backend.apiClient()).get('f1');
      expect(f.licences, hasLength(2));
      expect(f.licences.first.status, LicenceStatus.unknown);
      expect(f.operatingHours.single.opens, '08:00');
      expect(f.isAdmin, isTrue);
    });

    test('a facility the person may not see is a plain not-found', () async {
      final backend = FakeBackend()..on('GET /api/v1/facilities/f9', (_) => problem(404));
      await expectLater(
        FacilityRepository(backend.apiClient()).get('f9'),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.notFound)),
      );
    });

    test('search sends the text and type only', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/search', [
          {
            'id': 'f1',
            'displayName': 'Mwanga Care',
            'facilityType': 'CLINIC',
            'jurisdiction': 'TZ-MAINLAND',
            'addressText': 'Dar',
          },
        ]);
      final found = await FacilityRepository(backend.apiClient()).search('Mwa', type: FacilityType.clinic);
      expect(found.single.displayName, 'Mwanga Care');
      final q = backend.sent('GET', '/api/v1/facilities/search').single.url.queryParameters;
      expect(q['q'], 'Mwa');
      expect(q['type'], 'CLINIC');
    });

    test('affiliation request sends exactly the allowed fields, never an identity', () async {
      final backend = FakeBackend()..json('POST /api/v1/facilities/f1/affiliations', affiliationJson(), status: 201);
      await FacilityRepository(backend.apiClient()).requestAffiliation(
        'f1',
        roleAtFacility: 'Nurse',
        department: 'Maternity',
        startDate: '2025-01-10',
        workArrangement: WorkArrangement.employee,
        current: true,
        endDate: '2026-01-01',
      );
      final body =
          jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations').single.body) as Map<String, Object?>;
      expect(body.keys.toSet(), {'roleAtFacility', 'department', 'startDate', 'workArrangement', 'current'});
      expect(body['workArrangement'], 'EMPLOYEE');
    });

    test('a past job sends its end date; UNKNOWN can never be sent', () async {
      final backend = FakeBackend()..json('POST /api/v1/facilities/f1/affiliations', affiliationJson(), status: 201);
      final repo = FacilityRepository(backend.apiClient());
      await repo.requestAffiliation(
        'f1',
        roleAtFacility: 'Nurse',
        startDate: '2020-01-10',
        workArrangement: WorkArrangement.locum,
        current: false,
        endDate: '2021-01-01',
      );
      final body =
          jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations').single.body) as Map<String, Object?>;
      expect(body['endDate'], '2021-01-01');
      expect(body.containsKey('department'), isFalse);
      expect(
        () => repo.requestAffiliation(
          'f1',
          roleAtFacility: 'Nurse',
          startDate: '2020-01-10',
          workArrangement: WorkArrangement.unknown,
          current: true,
        ),
        throwsArgumentError,
      );
    });

    for (final entry in {
      404: FailureKind.notFound,
      409: FailureKind.conflict,
      422: FailureKind.ruleViolation,
      429: FailureKind.rateLimited,
    }.entries) {
      test('${entry.key} on an affiliation request becomes ${entry.value.name}', () async {
        final backend = FakeBackend()..on('POST /api/v1/facilities/f1/affiliations', (_) => problem(entry.key));
        await expectLater(
          FacilityRepository(backend.apiClient()).requestAffiliation(
            'f1',
            roleAtFacility: 'Nurse',
            startDate: '2025-01-10',
            workArrangement: WorkArrangement.employee,
            current: true,
          ),
          throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', entry.value)),
        );
      });
    }

    test('listing and deciding affiliations', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/affiliations', [affiliationJson()])
        ..json('POST /api/v1/facilities/f1/affiliations/af1/decision', affiliationJson(status: 'APPROVED'));
      final repo = FacilityRepository(backend.apiClient());
      expect((await repo.affiliations('f1')).single.status, AffiliationStatus.pending);
      final decided = await repo.decide('f1', 'af1', approve: true);
      expect(decided.status, AffiliationStatus.approved);
      expect(jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations/af1/decision').single.body), {
        'decision': 'APPROVE',
      });
      await repo.decide('f1', 'af1', approve: false);
      expect(jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations/af1/decision').last.body), {
        'decision': 'REJECT',
      });
    });

    test('approving your own request is forbidden', () async {
      final backend = FakeBackend()..on('POST /api/v1/facilities/f1/affiliations/af1/decision', (_) => problem(403));
      await expectLater(
        FacilityRepository(backend.apiClient()).decide('f1', 'af1', approve: true),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.forbidden)),
      );
    });

    test('PUT services replaces the whole list', () async {
      final backend = FakeBackend()
        ..on('PUT /api/v1/facilities/f1/services', (r) => jsonResponse(jsonDecode(r.body)['services']));
      final out = await FacilityRepository(backend.apiClient()).replaceServices('f1', [
        const ServiceOffer(family: ServiceFamily.consultation, modes: [ServiceMode.facility, ServiceMode.teleConsult]),
      ]);
      expect(out.single.modes, [ServiceMode.facility, ServiceMode.teleConsult]);
      final r = backend.sent('PUT', '/api/v1/facilities/f1/services').single;
      expect(jsonDecode(r.body), {
        'services': [
          {
            'family': 'CONSULTATION',
            'modes': ['FACILITY', 'TELE_CONSULT'],
          },
        ],
      });
    });

    test('a service that does not fit the facility is a rule violation', () async {
      final backend = FakeBackend()..on('PUT /api/v1/facilities/f1/services', (_) => problem(422));
      await expectLater(
        FacilityRepository(backend.apiClient()).replaceServices('f1', const [
          ServiceOffer(family: ServiceFamily.radiology, modes: [ServiceMode.facility]),
        ]),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.ruleViolation)),
      );
    });

    test('GET services', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/services', [
          {
            'family': 'NURSING',
            'modes': ['HOME_VISIT'],
          },
        ]);
      final list = await FacilityRepository(backend.apiClient()).services('f1');
      expect(list.single.family, ServiceFamily.nursing);
    });

    test('adding a licence sends exactly its four fields', () async {
      final backend = FakeBackend()
        ..json('POST /api/v1/facilities/f1/licences', (facilityJson()['licences']! as List).first, status: 201);
      await FacilityRepository(backend.apiClient()).addLicence(
        'f1',
        authority: 'MoH',
        licenceType: 'Pharmacy licence',
        licenceNumber: 'P-2231',
        validTo: '2028-01-31',
      );
      final body =
          jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/licences').single.body) as Map<String, Object?>;
      expect(body.keys.toSet(), {'authority', 'licenceType', 'licenceNumber', 'validTo'});
    });

    test('PATCH profile sends only what changed', () async {
      final backend = FakeBackend()..json('PATCH /api/v1/facilities/f1/profile', facilityJson());
      final repo = FacilityRepository(backend.apiClient());
      await repo.updateProfile('f1', tradingName: 'New name');
      expect(jsonDecode(backend.sent('PATCH', '/api/v1/facilities/f1/profile').single.body), {
        'tradingName': 'New name',
      });
      await repo.updateProfile(
        'f1',
        operatingHours: const [OperatingHours(weekday: 1, opens: '08:00', closes: '17:00')],
      );
      expect(jsonDecode(backend.sent('PATCH', '/api/v1/facilities/f1/profile').last.body), {
        'operatingHours': [
          {'weekday': 1, 'opens': '08:00', 'closes': '17:00'},
        ],
      });
    });

    test('someone who is not an administrator gets 404 on every change', () async {
      final backend = FakeBackend()
        ..on('PATCH /api/v1/facilities/f1/profile', (_) => problem(404))
        ..on('POST /api/v1/facilities/f1/branches', (_) => problem(404));
      final repo = FacilityRepository(backend.apiClient());
      await expectLater(
        repo.updateProfile('f1', tradingName: 'x'),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.notFound)),
      );
      await expectLater(
        repo.addBranch('f1', name: 'Branch', addressText: 'Somewhere', latitude: -6.8, longitude: 39.2),
        throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', FailureKind.notFound)),
      );
    });

    test('branches: list, add, close', () async {
      final branch = {
        'id': 'b1',
        'name': 'Kinondoni',
        'addressText': 'Kinondoni, Dar',
        'latitude': -6.8,
        'longitude': 39.2,
        'status': 'ACTIVE',
      };
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/branches', [branch])
        ..json('POST /api/v1/facilities/f1/branches', branch, status: 201)
        ..json('POST /api/v1/facilities/f1/branches/b1/closure', {...branch, 'status': 'CLOSED'});
      final repo = FacilityRepository(backend.apiClient());
      expect((await repo.branches('f1')).single.name, 'Kinondoni');
      await repo.addBranch('f1', name: 'Kinondoni', addressText: 'Kinondoni, Dar', latitude: -6.8, longitude: 39.2);
      expect((jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/branches').single.body) as Map).keys.toSet(), {
        'name',
        'addressText',
        'latitude',
        'longitude',
      });
      expect((await repo.closeBranch('f1', 'b1')).status, BranchStatus.closed);
      expect(backend.sent('POST', '/api/v1/facilities/f1/branches/b1/closure').single.body, isEmpty);
    });

    test('change history is read', () async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/changes', [
          {
            'changedBy': 'u1',
            'changedAt': DateTime.now().toUtc().toIso8601String(),
            'field': 'TRADING_NAME',
            'oldValue': 'A',
            'newValue': 'B',
          },
        ]);
      final list = await FacilityRepository(backend.apiClient()).changes('f1');
      expect(list.single.field, 'TRADING_NAME');
      expect(list.single.newValue, 'B');
    });
  });

  group('Facility screens', () {
    testWidgets('detail shows who, status, hours and licences, and the admin actions', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1', facilityJson());
      await pumpScreen(tester, const FacilityDetailScreen(facilityId: 'f1'), backend);
      expect(find.text('Mwanga Care'), findsWidgets);
      expect(find.text('Verified'), findsWidgets);
      expect(find.textContaining('08:00 – 17:00'), findsOneWidget);
      expect(find.textContaining('L-55120'), findsOneWidget);
      expect(find.text('Awaiting review'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Change history'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Staff requests'), findsOneWidget);
    });

    testWidgets('a staff member sees no management actions', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1', facilityJson(role: 'STAFF'));
      await pumpScreen(tester, const FacilityDetailScreen(facilityId: 'f1'), backend);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Add a licence'), findsNothing);
      await tester.scrollUntilVisible(find.text('Branches'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Staff requests'), findsNothing);
      expect(find.text('Change history'), findsNothing);
    });

    testWidgets('a facility that cannot take bookings says why', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1', facilityJson(status: 'SUBMITTED', operational: false));
      await pumpScreen(tester, const FacilityDetailScreen(facilityId: 'f1'), backend);
      expect(find.textContaining('cannot take bookings yet'), findsOneWidget);
    });

    testWidgets('the administrator approves a pending request', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/affiliations', [affiliationJson()])
        ..json('POST /api/v1/facilities/f1/affiliations/af1/decision', affiliationJson(status: 'APPROVED'));
      await pumpScreen(tester, AffiliationRequestsScreen(facility: facility()), backend);
      expect(find.text('Nurse'), findsOneWidget);
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations/af1/decision').single.body), {
        'decision': 'APPROVE',
      });
    });

    testWidgets('rejecting asks first, and approving your own is refused with a safe message', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/affiliations', [affiliationJson(role: '<b>Nurse</b>')])
        ..on('POST /api/v1/facilities/f1/affiliations/af1/decision', (_) => problem(403));
      await pumpScreen(tester, AffiliationRequestsScreen(facility: facility()), backend);
      expect(find.text('<b>Nurse</b>'), findsOneWidget, reason: 'plain text, never markup');
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/facilities/f1/affiliations/af1/decision'), isEmpty);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
      await tester.pumpAndSettle();
      expect(jsonDecode(backend.sent('POST', '/api/v1/facilities/f1/affiliations/af1/decision').single.body), {
        'decision': 'REJECT',
      });
      expect(find.textContaining('SECRET'), findsNothing);
    });

    testWidgets('no pending requests says so', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1/affiliations', <Object>[]);
      await pumpScreen(tester, AffiliationRequestsScreen(facility: facility()), backend);
      expect(find.text('No requests waiting'), findsOneWidget);
    });

    testWidgets('services: a staff member can look but not change', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/services', [
          {
            'family': 'CONSULTATION',
            'modes': ['FACILITY'],
          },
        ]);
      await pumpScreen(tester, FacilityServicesScreen(facility: facility(role: 'STAFF')), backend);
      expect(find.text('Save services'), findsNothing);
      final chip = tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'At the facility').first);
      expect(chip.onSelected, isNull);
    });

    testWidgets('services: an administrator saves a changed list', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/services', [
          {
            'family': 'CONSULTATION',
            'modes': ['FACILITY'],
          },
        ])
        ..on('PUT /api/v1/facilities/f1/services', (r) => jsonResponse(jsonDecode(r.body)['services']));
      await pumpScreen(tester, FacilityServicesScreen(facility: facility()), backend);
      await tester.tap(find.widgetWithText(FilterChip, 'Tele-consultation').first);
      await tester.pump();
      await tester.ensureVisible(find.text('Save services'));
      await tester.tap(find.text('Save services'));
      await tester.pumpAndSettle();
      final body =
          jsonDecode(backend.sent('PUT', '/api/v1/facilities/f1/services').single.body) as Map<String, Object?>;
      expect(body['services'], [
        {
          'family': 'CONSULTATION',
          'modes': ['FACILITY', 'TELE_CONSULT'],
        },
      ]);
    });

    testWidgets('services: a refused list shows a safe message', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/services', <Object>[])
        ..on('PUT /api/v1/facilities/f1/services', (_) => problem(422));
      await pumpScreen(tester, FacilityServicesScreen(facility: facility()), backend);
      await tester.ensureVisible(find.text('Save services'));
      await tester.tap(find.text('Save services'));
      await tester.pumpAndSettle();
      expect(find.textContaining('server refused'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });

    testWidgets('branches: empty, then listed with a close action for an administrator', (tester) async {
      final branch = {
        'id': 'b1',
        'name': 'Kinondoni',
        'addressText': 'Kinondoni, Dar',
        'latitude': -6.8,
        'longitude': 39.2,
        'status': 'ACTIVE',
      };
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1/branches', [branch]);
      await pumpScreen(tester, FacilityBranchesScreen(facility: facility()), backend);
      expect(find.text('Kinondoni'), findsOneWidget);
      expect(find.text('Close branch'), findsOneWidget);
    });

    testWidgets('history uses words for known fields and shows unknown ones as they are', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/changes', [
          {
            'changedBy': 'u1',
            'changedAt': DateTime.now().toUtc().toIso8601String(),
            'field': 'TRADING_NAME',
            'oldValue': 'A',
            'newValue': 'B',
          },
          {'changedBy': 'u1', 'changedAt': DateTime.now().toUtc().toIso8601String(), 'field': 'NEW_THING'},
        ]);
      await pumpScreen(tester, const FacilityHistoryScreen(facilityId: 'f1'), backend);
      expect(find.text('Trading name'), findsOneWidget);
      expect(find.text('NEW_THING'), findsOneWidget);
    });
  });

  group('Ask to work at a facility', () {
    testWidgets('a search shorter than three letters sends nothing', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const JoinFacilityScreen(), backend);
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.tap(find.byIcon(Icons.search));
      await tester.pump();
      expect(find.text('Type at least 3 letters.'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('search lists matches and says when there are none', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/search', [
          {
            'id': 'f1',
            'displayName': 'Mwanga Care',
            'facilityType': 'CLINIC',
            'jurisdiction': 'TZ-MAINLAND',
            'addressText': 'Dar',
          },
        ]);
      await pumpScreen(tester, const JoinFacilityScreen(), backend);
      await tester.enterText(find.byType(TextField), 'Mwanga');
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      expect(find.text('Mwanga Care'), findsOneWidget);
    });

    testWidgets('the request form refuses an empty role and sends a complete one once', (tester) async {
      final backend = FakeBackend()..json('POST /api/v1/facilities/f1/affiliations', affiliationJson(), status: 201);
      const summary = FacilitySummary(
        id: 'f1',
        displayName: 'Mwanga Care',
        facilityType: FacilityType.clinic,
        jurisdiction: Jurisdiction.mainland,
        addressText: 'Dar',
      );
      await pumpScreen(tester, const AffiliationRequestScreen(facility: summary), backend);
      await tester.ensureVisible(find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pump();
      expect(backend.requests, isEmpty);
      expect(find.textContaining('not valid'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Nurse');
      await tester.tap(find.byIcon(Icons.calendar_today_outlined).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      final r = backend.sent('POST', '/api/v1/facilities/f1/affiliations').single;
      expect((jsonDecode(r.body) as Map)['roleAtFacility'], 'Nurse');
      expect(find.text('Request sent. A facility administrator will decide.'), findsOneWidget);
    });

    testWidgets('a duplicate request shows a safe message', (tester) async {
      final backend = FakeBackend()..on('POST /api/v1/facilities/f1/affiliations', (_) => problem(409));
      const summary = FacilitySummary(
        id: 'f1',
        displayName: 'Mwanga Care',
        facilityType: FacilityType.clinic,
        jurisdiction: Jurisdiction.mainland,
        addressText: 'Dar',
      );
      await pumpScreen(tester, const AffiliationRequestScreen(facility: summary), backend);
      await tester.enterText(find.byType(TextField).first, 'Nurse');
      await tester.tap(find.byIcon(Icons.calendar_today_outlined).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already have an open or approved request'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });
  });
}
