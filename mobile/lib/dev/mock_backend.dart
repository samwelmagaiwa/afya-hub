// An in-memory stand-in for the backend, so the whole app can be used and looked at with no server and no Keycloak.
//
// It is switched on only by `--dart-define=USE_MOCK_DATA=true` in a debug or profile build (see [kUseMockData]); a
// release build ignores the flag, so this can never replace the real backend in production. Every name, number and
// address here is invented. The app's own code runs unchanged: repositories, error mapping and screens are the real
// ones, and only the HTTP client is replaced by [MockBackend.client]. Changes (a booking, a cancellation, a read
// notification, a new dependant, a recorded consultation) are kept in memory until the app is restarted. Nothing is
// written to disk and no request leaves the device.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// True only for a non-release build started with `--dart-define=USE_MOCK_DATA=true`. Being a compile-time constant,
/// the mock code is removed from release builds.
const bool kUseMockData = !kReleaseMode && bool.fromEnvironment('USE_MOCK_DATA');

/// Which kind of person the mock account is. `--dart-define=MOCK_ROLE=patient|professional|both|new`. A `new` account
/// has no patient record and no professional application yet, so the role chooser and the registration forms are shown.
enum MockRole { patient, professional, both, newUser }

MockRole mockRoleFromEnvironment() => switch (const String.fromEnvironment('MOCK_ROLE')) {
  'professional' => MockRole.professional,
  'both' => MockRole.both,
  'new' => MockRole.newUser,
  _ => MockRole.patient,
};

class MockBackend {
  MockBackend({this.role = MockRole.patient}) {
    _seed();
  }

  final MockRole role;

  /// Set by registering inside the mock, so a new account becomes a patient or an applicant in the same session.
  var _registeredPatient = false;
  var _patientLanguage = 'sw';
  var _applied = false;

  bool get _isPatient => role == MockRole.patient || role == MockRole.both || _registeredPatient;
  bool get _isProfessional => role == MockRole.professional || role == MockRole.both || _applied;

  static const _patientId = 'PTZ-7K2M9-QX4R8';
  static const _providerName = 'Dr Amina Mushi';
  static const _facilityName = 'Mikocheni Clinic';
  static const _facilityAddress = 'Mikocheni B, Dar es Salaam';

  final _random = Random(7);
  final _appointments = <Map<String, Object?>>[];
  final _notifications = <Map<String, Object?>>[];
  final _dependants = <Map<String, Object?>>[];
  final _consents = <String, Map<String, Object?>>{};
  final _encounters = <Map<String, Object?>>[];
  final _records = <String, List<Map<String, Object?>>>{};
  final _procedures = <String, List<Map<String, Object?>>>{};
  final _prescriptions = <Map<String, Object?>>[];
  final _payments = <String, Map<String, Object?>>{};
  final _paymentReads = <String, int>{};
  final _slots = <String, Map<String, Object?>>{};
  final _published = <Map<String, Object?>>[];
  final _payouts = <Map<String, Object?>>[];
  final String _payoutNumber = '255*****678';
  String? _pendingPayoutNumber;
  DateTime? _pendingPayoutAt;
  var _next = 100;

  late final http.Client client = MockClient((request) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final body = request.body.isEmpty ? <String, Object?>{} : _decode(request.body);
    final result = _route(request.method, request.url.path, request.url.queryParameters, body);
    if (result == null) return _json({'status': 404, 'title': 'Not found'}, 404);
    if (result is _NoContent) return http.Response('', 204);
    if (result is _RuleViolation) return _json({'title': 'Rule violation', 'status': 422}, 422);
    if (result is _Conflict) return _json({'title': 'Conflict', 'status': 409}, 409);
    if (result is _Created) return _json(result.value, 201);
    return _json(result);
  });

  // Time helpers -------------------------------------------------------------------------------------------------

  static String _iso(DateTime t) => t.toUtc().toIso8601String();
  static DateTime _ago(Duration d) => DateTime.now().toUtc().subtract(d);
  static DateTime _in(Duration d) => DateTime.now().toUtc().add(d);

  String _id(String prefix) => '$prefix${_next++}';

  static bool _payoutOpen(Map<String, Object?> p) =>
      const {'REQUESTED', 'REVIEWED', 'APPROVED', 'SUBMITTED'}.contains(p['status']);

  Map<String, Object?> _payoutAccountJson() => {
    'activeNumber': _payoutNumber,
    'activeSince': _iso(_ago(const Duration(days: 30))),
    'pendingNumber': _pendingPayoutNumber,
    'pendingEffectiveAt': _pendingPayoutAt == null ? null : _iso(_pendingPayoutAt!),
  };

  static Map<String, Object?> _decode(String text) {
    final value = jsonDecode(text);
    return value is Map<String, Object?> ? value : <String, Object?>{};
  }

  static http.Response _json(Object body, [int status = 200]) {
    return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});
  }

  // Follow-up and pharmacy --------------------------------------------------------------------------------------

  final _shares = <Map<String, Object?>>[];
  List<Object?>? _followUpAnswers;

  Map<String, Object?> _share(String id) => {
    'id': id,
    'prescriptionId': 'rx1',
    'facilityId': 'fac-1',
    'facilityName': _facilityName,
    'status': 'WAITING',
    'sharedAt': _iso(DateTime.now()),
    'expiresAt': _iso(_in(const Duration(days: 3))),
    'dispensings': <Object?>[],
  };

  Map<String, Object?> _followUp({required bool forPatient}) {
    final answered = _followUpAnswers != null;
    return {
      'id': 'fu1',
      'episodeId': 'ep1',
      'status': answered ? 'RESPONDED' : 'DUE',
      'dueAt': _iso(_ago(const Duration(hours: 2))),
      'answerBy': _iso(_in(const Duration(days: 6))),
      'channel': 'IN_APP',
      'subjectPublicId': _patientId,
      'episodeTitle': 'Chest infection',
      'questions': [
        {'id': 'q1', 'text': 'Are you short of breath?', 'type': 'YES_NO', if (!forPatient) 'redFlagOn': 'YES'},
        {'id': 'q2', 'text': 'How bad is the cough today?', 'type': 'SCALE_0_10'},
        {'id': 'q3', 'text': 'Anything else you want to tell us?', 'type': 'SHORT_TEXT'},
      ],
      'response': answered ? {'answers': _followUpAnswers, 'respondedAt': _iso(DateTime.now())} : null,
    };
  }

  // Seed data ----------------------------------------------------------------------------------------------------

  Map<String, Object?> _appointment(
    String id,
    String status,
    DateTime start, {
    String mode = 'FACILITY',
    String family = 'CONSULTATION',
    String providerName = _providerName,
    String? reason,
    String? subject,
  }) => {
    'id': id,
    'status': status,
    'statusReason': ?reason,
    'startsAt': _iso(start),
    'endsAt': _iso(start.add(const Duration(minutes: 30))),
    'family': family,
    'mode': mode,
    'providerId': 'prov-1',
    'providerName': providerName,
    'facilityId': 'fac-1',
    'facilityName': _facilityName,
    'facilityAddress': _facilityAddress,
    'subject': {'publicId': subject ?? _patientId},
  };

  static const _price = {
    'serviceAmount': 25000,
    'travelAmount': 0,
    'consumablesAmount': 0,
    'platformFeeAmount': 2500,
    'taxAmount': 0,
    'totalAmount': 27500,
    'currency': 'TZS',
  };

  Map<String, Object?> _prescription(String id, String encounterId, {String status = 'ACTIVE'}) => {
    'id': id,
    'encounterId': encounterId,
    'status': status,
    'issuedAt': _iso(_ago(const Duration(days: 10))),
    'expiresAt': _iso(_in(const Duration(days: 20))),
    'prescriberName': _providerName,
    'professionCode': 'MEDICAL_PRACTITIONER',
    'patientReference': _patientId,
    'items': [
      {
        'medicine': 'Amoxicillin',
        'strength': '500 mg',
        'form': 'capsule',
        'route': 'ORAL',
        'dose': '1 capsule',
        'frequency': 'three times a day',
        'durationDays': 7,
        'quantity': 21,
        'quantityUnit': 'capsules',
        'instructions': 'Take after food.',
      },
      {
        'medicine': 'Paracetamol',
        'strength': '500 mg',
        'route': 'ORAL',
        'dose': '2 tablets',
        'frequency': 'when in pain, at most four times a day',
        'durationDays': 3,
        'quantity': 12,
        'quantityUnit': 'tablets',
      },
    ],
  };

  void _seed() {
    _prescriptions.add(_prescription('rx1', 'e1'));
    _appointments.addAll([
      _appointment('a1', 'CONFIRMED', _in(const Duration(days: 1, hours: 2))),
      _appointment('a3', 'PENDING_PROVIDER', _in(const Duration(days: 4)), subject: 'PTZ-5R9D4-LM2X7'),
      _appointment(
        'a5',
        'CONFIRMED',
        _in(const Duration(days: 2, hours: 5)),
        family: 'NURSING',
        subject: 'PTZ-2C6F8-HK3Q9',
      ),
      _appointment('a6', 'AWAITING_PAYMENT', _in(const Duration(days: 3)))
        ..['price'] = _price
        ..['paymentDueAt'] = _iso(_in(const Duration(hours: 20))),
      _appointment('a2', 'CANCELLED', _ago(const Duration(days: 3)), reason: 'PATIENT_REQUEST'),
      _appointment('a4', 'COMPLETED', _ago(const Duration(days: 10))),
    ]);
    for (final h in [6, 7, 9]) {
      final day = _in(const Duration(days: 2));
      final at = DateTime.utc(day.year, day.month, day.day, h);
      _published.add({
        'id': 'av$h',
        'facilityId': 'fac-1',
        'family': 'CONSULTATION',
        'mode': 'FACILITY',
        'equipmentModel': null,
        'startsAt': _iso(at),
        'endsAt': _iso(at.add(const Duration(minutes: 30))),
        'state': h == 9 ? 'BOOKED' : 'OPEN',
      });
    }
    _notifications.addAll([
      _note('n1', 'APPOINTMENT_CONFIRMED', 'a1', _ago(const Duration(hours: 2)), read: false),
      _note('n2', 'APPOINTMENT_REMINDER', 'a1', _ago(const Duration(hours: 1)), read: false),
      _note('n3', 'APPOINTMENT_CANCELLED', 'a2', _ago(const Duration(days: 3)), read: true),
    ]);
    _dependants.add({
      'id': 'd1',
      'patientId': 'PTZ-3H8N2-VB6C1',
      'relationship': 'CHILD',
      'validUntil': '2031-05-01',
      'inForce': true,
    });
    _consents['NOTIFICATIONS'] = {'purpose': 'NOTIFICATIONS', 'status': 'GRANTED', 'noticeVersion': '2026-1'};
    _consents['SERVICE_IMPROVEMENT'] = {'purpose': 'SERVICE_IMPROVEMENT', 'status': 'NOT_SET'};
    final done = {
      'id': 'e1',
      'appointmentId': 'a4',
      'status': 'COMPLETED',
      'startedAt': _iso(_ago(const Duration(days: 10))),
      'completedAt': _iso(_ago(const Duration(days: 10, minutes: -25))),
      'family': 'CONSULTATION',
      'mode': 'FACILITY',
      'providerName': _providerName,
      'facilityId': 'fac-1',
      'subject': {'publicId': _patientId},
    };
    _encounters.add(done);
    _records['e1'] = [
      {
        'id': 'r1',
        'type': 'ASSESSMENT',
        'body': 'Mild seasonal allergy. BP 118/76, pulse 72.\nNo red flags.',
        'authorName': _providerName,
        'signedAt': _iso(_ago(const Duration(days: 10, minutes: -20))),
      },
      {
        'id': 'r2',
        'type': 'ADVICE',
        'body': 'Rest, fluids, return if symptoms last more than a week.',
        'authorName': _providerName,
        'signedAt': _iso(_ago(const Duration(days: 10, minutes: -22))),
      },
    ];
    _procedures['e1'] = [];
  }

  Map<String, Object?> _note(String id, String kind, String subject, DateTime at, {required bool read}) => {
    'id': id,
    'kind': kind,
    'subjectId': subject,
    'createdAt': _iso(at),
    'read': read,
  };

  /// Verified for the seeded professional; a person who applied inside the mock waits for a person to verify.
  Map<String, Object?> get _professional => _applied && role == MockRole.newUser
      ? {..._verified, 'status': 'SUBMITTED', 'bookable': false, 'statusLabel': 'Submitted'}
      : _verified;

  static const _verified = {
    'id': 'pro-1',
    'profession': 'MEDICAL_PRACTITIONER',
    'jurisdiction': 'TZ-MAINLAND',
    'displayName': _providerName,
    'status': 'VERIFIED',
    'registrationNumberMasked': '****4821',
    'bookable': true,
    'statusLabel': 'Verified',
  };

  Map<String, Object?> get _facility => {
    'id': 'fac-1',
    'legalName': 'Mikocheni Clinic Ltd',
    'tradingName': _facilityName,
    'facilityType': 'CLINIC',
    'jurisdiction': 'TZ-MAINLAND',
    'addressText': _facilityAddress,
    'status': 'VERIFIED',
    'operational': true,
    'myRole': 'OWNER',
    'hfrIdentifier': 'HFR-104233',
    'licences': [
      {
        'id': 'lic-1',
        'authority': 'Ministry of Health',
        'licenceType': 'Clinic licence',
        'licenceNumber': 'L-55120',
        'validTo': '2030-06-30',
        'status': 'VERIFIED',
        'valid': true,
      },
    ],
    'operatingHours': [
      for (var d = 1; d <= 5; d++) {'weekday': d, 'opens': '08:00:00', 'closes': '17:00:00'},
    ],
  };

  Map<String, Object?> _slot(int day, int hour) {
    final id = 's$day$hour';
    final start = DateTime.now().toUtc().add(Duration(days: day));
    final at = DateTime.utc(start.year, start.month, start.day, hour);
    return _slots[id] ??= {
      'id': id,
      'facilityId': 'fac-1',
      'facilityName': _facilityName,
      'family': 'CONSULTATION',
      'mode': 'FACILITY',
      'startsAt': _iso(at),
      'endsAt': _iso(at.add(const Duration(minutes: 30))),
    };
  }

  Map<String, Object?>? _find(List<Map<String, Object?>> list, String id) {
    for (final item in list) {
      if (item['id'] == id) return item;
    }
    return null;
  }

  // Routing ------------------------------------------------------------------------------------------------------

  Map<String, Object?> _medicine() => {
    'id': 'med-1',
    'ingredient': 'Paracetamol',
    'brand': null,
    'strength': '500 mg',
    'dosageForm': 'TABLET',
    'packSize': 20,
    'packUnit': 'tablets',
    'prescriptionRequired': false,
  };

  // Orders, held in memory like the rest of the demo.
  late final _orders = <Map<String, Object?>>[_order('ord1', 'ACCEPTED')];

  Map<String, Object?> _order(String id, String status, {int quantity = 2, bool delivery = false}) {
    final answered = status != 'SUBMITTED';
    return {
      'id': id,
      'status': status,
      'facilityId': 'fac-1',
      'pharmacyName': _facilityName,
      'patientId': _patientId,
      'shareId': null,
      'fulfilment': delivery ? 'DELIVERY' : 'PICKUP',
      'createdAt': _iso(_ago(const Duration(hours: 2))),
      'respondBy': _iso(_in(const Duration(hours: 20))),
      'lines': [
        {
          'line': 1,
          'medicine': _medicine(),
          'quantity': quantity,
          'acceptedQuantity': answered ? quantity : null,
          'unitPriceTzs': answered ? 4800 : null,
        },
      ],
      'totalTzs': answered ? quantity * 4800 : null,
      'rejectionReason': null,
      'handoverCode': null,
      'delivery': null,
    };
  }

  Object? _orderRoute(String method, String path, Map<String, Object?> body) {
    if (method == 'GET' && (path == '/api/v1/patients/me/pharmacy-orders' || path == '/api/v1/pharmacies/fac-1/orders')) {
      return {'items': _orders};
    }
    if (method == 'POST' && path == '/api/v1/pharmacy-orders') {
      final line = (body['lines'] as List).first as Map;
      final order = _order(
        'ord${_orders.length + 1}',
        'SUBMITTED',
        quantity: line['quantity'] as int,
        delivery: body['fulfilment'] == 'DELIVERY',
      );
      _orders.insert(0, order);
      return order;
    }
    final parts = path.split('/');
    final at = parts.indexWhere((p) => p == 'pharmacy-orders');
    if (at < 0 || parts.length <= at + 1) return null;
    final order = _find(_orders, parts[at + 1]);
    if (order == null) return null;
    final action = parts.length > at + 2 ? parts[at + 2] : '';
    switch (action) {
      case 'confirmation':
        order['status'] = 'CONFIRMED';
        order['handoverCode'] = '123456';
      case 'cancellation':
        order['status'] = 'CANCELLED';
        order['handoverCode'] = null;
      case 'decision':
        order['status'] = body['rejectionReason'] == null ? 'ACCEPTED' : 'REJECTED';
        order['rejectionReason'] = body['rejectionReason'];
      case 'ready':
        order['status'] = 'READY';
      case 'handover':
        order['status'] = 'COMPLETED';
        order['handoverCode'] = null;
    }
    return order;
  }

  // Laboratory and radiology: fixed examples, enough to look at every screen.
  Object? _diagnosticsRoute(String method, String path) {
    final at = _iso(_ago(const Duration(days: 1)));
    final labOrder = {
      'id': 'lab1',
      'encounterId': 'enc-1',
      'facilityId': 'fac-1',
      'laboratoryName': _facilityName,
      'patientId': _patientId,
      'clinicianName': 'Dr Amina Mushi',
      'status': 'COMPLETED',
      'createdAt': at,
      'specimens': [
        {'id': 'spec1', 'accession': 'LAB-DEMO1', 'collectedAt': at, 'state': 'RECEIVED', 'rejectionReason': null},
      ],
      'tests': [
        {
          'testId': 'test1',
          'code': 'HB',
          'name': 'Haemoglobin',
          'result': {
            'version': 1,
            'values': [
              {'analyte': 'Haemoglobin', 'value': '13.1', 'unit': 'g/dL', 'referenceRange': '12-16'},
            ],
            'critical': false,
            'authorised': true,
            'acknowledged': false,
            'correctionReason': null,
            'enteredAt': at,
            'authorisedAt': at,
          },
        },
      ],
    };
    final imagingOrder = {
      'id': 'img1',
      'encounterId': 'enc-1',
      'facilityId': 'fac-1',
      'centreName': _facilityName,
      'patientId': _patientId,
      'clinicianName': 'Dr Amina Mushi',
      'examination': {
        'id': 'exam1',
        'code': 'CXR',
        'name': 'Chest X-ray',
        'modality': 'XRAY',
        'preparation': null,
        'status': 'ACTIVE',
      },
      'status': 'ORDERED',
      'createdAt': at,
      'scheduledFor': null,
      'performedAt': null,
      'report': null,
    };
    if (path.contains('/critical-')) return {'items': <Object>[]};
    if (path.endsWith('/mine')) {
      return {
        'items': [
          {'facilityId': 'fac-1', 'name': _facilityName, 'addressText': 'Dar es Salaam'},
        ],
      };
    }
    if (method == 'GET' && path.endsWith('lab-orders')) return {'items': [labOrder]};
    if (method == 'GET' && path.endsWith('imaging-orders')) return {'items': [imagingOrder]};
    if (method == 'GET' && path.endsWith('/orders')) {
      return {'items': [path.contains('/laboratories/') ? labOrder : imagingOrder]};
    }
    if (method == 'GET' && path.endsWith('/tests')) {
      return {
        'items': [
          {
            'test': {
              'id': 'test1',
              'code': 'HB',
              'name': 'Haemoglobin',
              'specimenType': 'Blood',
              'preparation': null,
              'status': 'ACTIVE',
            },
            'priceTzs': 8000,
            'offered': true,
          },
        ],
      };
    }
    if (method == 'GET' && path.endsWith('/examinations')) {
      return {
        'items': [
          {'examination': imagingOrder['examination'], 'priceTzs': 30000, 'offered': true},
        ],
      };
    }
    return path.contains('imaging') ? imagingOrder : labOrder;
  }

  static final _diagnostics = RegExp(r'critical-lab-results|critical-imaging-reports|lab-orders|imaging-orders|lab-specimens|/laboratories/|/radiology-centres/');

  Object? _route(String method, String path, Map<String, String> query, Map<String, Object?> body) {
    if (_diagnostics.hasMatch(path)) return _diagnosticsRoute(method, path);
    if (path.contains('pharmacy-orders') || path == '/api/v1/pharmacies/fac-1/orders') {
      return _orderRoute(method, path, body);
    }
    final key = '$method $path';
    switch (key) {
      case 'GET /api/v1/patients/me/follow-ups' || 'GET /api/v1/professionals/me/follow-ups':
        return {
          'items': [_followUp(forPatient: path.startsWith('/api/v1/patients'))],
        };
      case 'GET /api/v1/patients/me/pharmacy-shares':
        return {'items': _shares};
      case 'POST /api/v1/pharmacy-shares':
        final share = _share('sh${_shares.length + 1}');
        _shares.insert(0, share);
        return share;
      case 'GET /api/v1/medicines':
        return {
          'items': [_medicine()],
        };
      case 'GET /api/v1/medicines/med-1/availability':
        return {
          'medicine': _medicine(),
          'items': [
            {
              'facilityId': 'fac-1',
              'name': 'Mwenge Pharmacy',
              'addressText': 'Mwenge, Dar es Salaam',
              'distanceKm': 1.4,
              'openNow': true,
              'unitPriceTzs': 4800,
              'confirmedAt': DateTime.now().toUtc().subtract(const Duration(hours: 3)).toIso8601String(),
              'stale': false,
            },
          ],
        };
      case 'GET /api/v1/pharmacies/mine':
        return {
          'items': [
            {'facilityId': 'fac-1', 'name': _facilityName, 'addressText': _facilityAddress},
          ],
        };
      case 'GET /api/v1/pharmacies/fac-1/prescription-shares':
        return {
          'items': [
            {
              'shareId': 'sh1',
              'status': 'WAITING',
              'patientReference': _patientId,
              'prescriberName': _providerName,
              'professionCode': 'MEDICAL_PRACTITIONER',
              'sharedAt': _iso(_ago(const Duration(hours: 1))),
              'expiresAt': _iso(_in(const Duration(days: 3))),
              'itemCount': 1,
            },
          ],
        };
      // Phone sign-in, first step. The mock gateway accepts the code 123456 (see mock_app.dart).
      case 'POST /api/v1/auth/otp/challenges':
        return _Created({'challengeId': '00000000-0000-4000-8000-000000000001', 'validForSeconds': 300, 'resendAfterSeconds': 60});
      case 'GET /api/v1/users/me':
        return {
          'id': 'u1',
          'status': 'ACTIVE',
          'roles': [if (_isPatient) 'PATIENT', if (_isProfessional) 'PROFESSIONAL'],
        };
      case 'GET /api/v1/patients/me':
        return _isPatient ? {'patientId': _patientId, 'preferredLanguage': _patientLanguage, 'status': 'ACTIVE'} : null;
      case 'POST /api/v1/patients/me':
        _registeredPatient = true;
        _patientLanguage = body['preferredLanguage'] == 'en' ? 'en' : 'sw';
        return _Created({'patientId': _patientId, 'preferredLanguage': _patientLanguage, 'status': 'ACTIVE'});
      case 'GET /api/v1/patients/me/identity':
        return {'legalName': 'Neema Joseph Kileo', 'dateOfBirth': '1991-03-14', 'phone': '+255712000111'};
      case 'GET /api/v1/professionals/me':
        return _isProfessional ? _professional : null;
      case 'POST /api/v1/professional-registry/lookups':
        return {'lookupId': _id('lk'), 'outcome': 'NOT_AUTHORIZED', 'expiresAt': _iso(_in(const Duration(hours: 24)))};
      case 'POST /api/v1/professionals/submissions':
        _applied = true;
        return _Created({..._verified, 'status': 'SUBMITTED', 'bookable': false, 'statusLabel': 'Submitted'});
      case 'GET /api/v1/facilities/search':
        return [
          {
            'id': 'fac-1',
            'displayName': _facilityName,
            'facilityType': 'CLINIC',
            'jurisdiction': 'TZ-MAINLAND',
            'addressText': _facilityAddress,
          },
        ];
      case 'GET /api/v1/facilities/mine':
        return role == MockRole.professional || role == MockRole.both ? [_facility] : <Object>[];
      case 'POST /api/v1/facilities':
        return {..._facility, 'id': _id('fac-'), 'status': 'SUBMITTED', 'operational': false};
      case 'GET /api/v1/payouts/balance':
        if (!_isProfessional) return null;
        final committed = _payouts.where(_payoutOpen).fold<int>(0, (sum, p) => sum + (p['amount']! as int));
        return {
          'availableAmount': 185000 - committed,
          'inHoldAmount': 60000,
          'notCompletedAmount': 25000,
          'disputedAmount': 0,
          'committedAmount': committed,
          'shortfallAmount': 0,
          'minimumAmount': 10000,
          'maximumAmount': 5000000,
          'holdDays': 7,
          'destinationReady': true,
          'payoutOpen': _payouts.any(_payoutOpen),
          'currency': 'TZS',
        };
      case 'GET /api/v1/payouts/account':
        return _isProfessional ? _payoutAccountJson() : null;
      case 'PUT /api/v1/payouts/account':
        if (!_isProfessional) return null;
        final digits = '${body['phoneNumber'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length < 9) return const _RuleViolation();
        _pendingPayoutNumber = '255*****${digits.substring(digits.length - 3)}';
        _pendingPayoutAt = _in(const Duration(hours: 48));
        return _payoutAccountJson();
      case 'DELETE /api/v1/payouts/account/pending':
        _pendingPayoutNumber = null;
        _pendingPayoutAt = null;
        return _payoutAccountJson();
      case 'POST /api/v1/payouts':
        if (!_isProfessional) return null;
        final amount = body['amount'];
        if (amount is! int || amount < 10000 || amount > 185000 || _payouts.any(_payoutOpen)) {
          return const _RuleViolation();
        }
        final payout = {
          'id': _id('po-'),
          'amount': amount,
          'currency': 'TZS',
          'status': 'REQUESTED',
          'destination': _payoutNumber,
          'createdAt': _iso(DateTime.now()),
          'settledAt': null,
        };
        _payouts.insert(0, payout);
        return _Created(payout);
      case 'GET /api/v1/payouts':
        return _isProfessional ? {'items': _payouts} : null;
      case 'GET /api/v1/notifications':
        return {'unread': _notifications.where((n) => n['read'] == false).length, 'items': _notifications};
      case 'POST /api/v1/notifications/read-all':
        for (final n in _notifications) {
          n['read'] = true;
        }
        return const _NoContent();
      case 'GET /api/v1/appointments':
        return _mine(query['status']);
      case 'POST /api/v1/appointments':
        return _book(body);
      case 'GET /api/v1/professionals/me/appointments':
        return _isProfessional ? _assigned(query['status']) : null;
      case 'GET /api/v1/patients/me/prescriptions':
        return _isPatient ? _prescriptions : null;
      case 'POST /api/v1/payments/intents':
        return _openPayment(body);
      case 'GET /api/v1/patients/me/dependants':
        return _dependants;
      case 'POST /api/v1/patients/me/dependants':
        return _addDependant(body);
      case 'GET /api/v1/patients/me/consents':
        return _consents.values.toList();
      case 'POST /api/v1/patients/me/consents':
        return _setConsent(body);
      case 'GET /api/v1/patients/me/encounters':
        return _isPatient ? _encounters.where((e) => (e['subject'] as Map)['publicId'] == _patientId).toList() : null;
      case 'GET /api/v1/professionals/me/encounters':
        return _isProfessional ? _encounters : null;
      case 'GET /api/v1/discovery/providers':
        return _providers;
      case 'GET /api/v1/discovery/facilities':
        return _facilities;
      case 'GET /api/v1/nursing/procedures':
        return [_woundDressing];
      case 'GET /api/v1/professionals/me/availability':
        if (!_isProfessional) return null;
        final live = _published.where((s) => s['state'] != 'WITHDRAWN').toList()
          ..sort((a, b) => (a['startsAt'] as String).compareTo(b['startsAt'] as String));
        return live;
      case 'POST /api/v1/professionals/me/availability':
        return _isProfessional ? _publish(body) : null;
      case 'GET /api/v1/public/emergency-guidance':
        return query['lang'] == 'en'
            ? {
                'title': 'In an emergency',
                'message': 'Call the national emergency number now.',
                'steps': ['Stay calm.', 'Call for help.', 'Do not move an injured person unless they are in danger.'],
                'disclaimer': 'This is general guidance, not medical advice.',
                'reviewStatus': 'APPROVED',
                'emergencyNumber': '114',
              }
            : {
                'title': 'Katika dharura',
                'message': 'Piga simu ya dharura ya taifa sasa hivi.',
                'steps': ['Tulia.', 'Omba msaada.', 'Usimsogeze mgonjwa aliyejeruhiwa isipokuwa yuko hatarini.'],
                'disclaimer': 'Huu ni mwongozo wa jumla, si ushauri wa kitabibu.',
                'reviewStatus': 'APPROVED',
                'emergencyNumber': '114',
              };
    }
    return _dynamic(method, path, body);
  }

  /// Routes with an id in the path.
  Object? _dynamic(String method, String path, Map<String, Object?> body) {
    final parts = path.split('/');
    // /api/v1/<area>/<id>[/<action>]
    if (parts.length < 5) return null;
    final area = parts[3];
    final id = parts[4];
    final action = parts.length > 5 ? parts.sublist(5).join('/') : '';

    switch ('$method $area $action') {
      case 'GET follow-ups ':
        return _followUp(forPatient: _isPatient);
      case 'POST follow-ups responses':
        _followUpAnswers = body['answers'] as List<Object?>?;
        return _followUp(forPatient: true);
      case 'POST pharmacy-shares revocation':
        final share = _find(_shares, id);
        if (share == null) return null;
        share['status'] = 'REVOKED';
        return share;
      case 'GET pharmacy-shares ':
        return {
          'id': id,
          'status': 'WAITING',
          'patientReference': _patientId,
          'prescriberName': _providerName,
          'professionCode': 'MEDICAL_PRACTITIONER',
          'issuedAt': _iso(_ago(const Duration(days: 1))),
          'prescriptionExpiresAt': _iso(_in(const Duration(days: 29))),
          'expiresAt': _iso(_in(const Duration(days: 3))),
          'items': [
            {
              'line': 1,
              'medicine': 'Amoxicillin',
              'strength': '500 mg',
              'form': 'capsule',
              'route': 'ORAL',
              'dose': '1 capsule',
              'frequency': 'three times a day',
              'durationDays': 7,
              'quantity': 21,
              'quantityUnit': 'capsules',
              'dispensedQuantity': 0,
              'remainingQuantity': 21,
            },
          ],
          'dispensings': <Object?>[],
        };
      case 'GET appointments ':
        return _find(_appointments, id);
      case 'POST payouts cancel':
        final payout = _find(_payouts, id);
        if (payout == null) return null;
        if (payout['status'] != 'REQUESTED' && payout['status'] != 'REVIEWED') return const _RuleViolation();
        payout['status'] = 'CANCELLED';
        return payout;
      case 'POST appointments cancel':
        return _setStatus(
          id,
          'CANCELLED',
          reason: _isProfessional && !_isPatient ? 'PROVIDER_REQUEST' : 'PATIENT_REQUEST',
        );
      case 'POST appointments reschedule':
        return _reschedule(id, body);
      case 'POST appointments decision':
        final accept = body['decision'] == 'ACCEPT';
        return _setStatus(id, accept ? 'CONFIRMED' : 'CANCELLED', reason: accept ? null : 'PROVIDER_DECLINED');
      case 'POST appointments reschedule-request':
        return _setStatus(id, 'RESCHEDULE_REQUESTED');
      case 'POST appointments outcome':
        return _setStatus(id, body['outcome'] == 'NO_SHOW' ? 'NO_SHOW' : 'COMPLETED');
      case 'POST appointments check-in':
        return _setStatus(id, 'CHECKED_IN');
      case 'POST appointments encounter':
        return _startEncounter(id);
      case 'POST notifications read':
        final n = _find(_notifications, id);
        if (n == null) return null;
        n['read'] = true;
        return const _NoContent();
      case 'DELETE dependants ':
        return null;
      case 'GET patients dependants/d1/identity':
        return {'legalName': 'Neema Joseph', 'dateOfBirth': '2019-04-02'};
      case 'GET facilities ':
        return id == 'fac-1' ? _facility : null;
      case 'GET facilities services':
        return [
          {
            'family': 'CONSULTATION',
            'modes': ['FACILITY', 'TELE_CONSULT'],
          },
          {
            'family': 'NURSING',
            'modes': ['FACILITY', 'HOME_VISIT'],
          },
        ];
      case 'PUT facilities services':
        return body['services'];
      case 'GET facilities branches':
        return [
          {
            'id': 'br-1',
            'name': 'Mikocheni Main',
            'addressText': _facilityAddress,
            'latitude': -6.77,
            'longitude': 39.25,
            'status': 'ACTIVE',
          },
        ];
      case 'GET facilities affiliations':
        return [
          {
            'id': 'af-1',
            'roleAtFacility': 'Nurse',
            'department': 'Maternity',
            'status': 'PENDING',
            'requestedAt': _iso(_ago(const Duration(hours: 5))),
            'startDate': '2025-03-01',
            'workArrangement': 'EMPLOYEE',
            'current': true,
          },
        ];
      case 'POST facilities affiliations':
        return _Created({
          'id': _id('af-'),
          'roleAtFacility': body['roleAtFacility'],
          'department': body['department'],
          'status': 'PENDING',
          'requestedAt': _iso(DateTime.now()),
          'startDate': body['startDate'],
          'workArrangement': body['workArrangement'],
          'current': body['current'],
        });
      case 'POST facilities affiliations/af-1/decision':
        return {
          'id': 'af-1',
          'roleAtFacility': 'Nurse',
          'status': body['decision'] == 'APPROVE' ? 'APPROVED' : 'REJECTED',
          'requestedAt': _iso(_ago(const Duration(hours: 5))),
          'startDate': '2025-03-01',
          'workArrangement': 'EMPLOYEE',
          'current': true,
        };
      case 'GET facilities changes':
        return [
          {
            'changedBy': 'u-1',
            'changedAt': _iso(_ago(const Duration(days: 2))),
            'field': 'TRADING_NAME',
            'oldValue': 'Mikocheni Clinic Ltd',
            'newValue': _facilityName,
          },
        ];
      case 'GET payments ':
        return _readPayment(id);
      case 'GET prescriptions ':
        return _find(_prescriptions, id);
      case 'POST prescriptions cancellation':
        return _cancelPrescription(id, body);
      case 'GET encounters prescriptions':
        return {'items': _prescriptions.where((p) => p['encounterId'] == id).toList()};
      case 'POST encounters prescriptions':
        return _issuePrescription(id, body);
      case 'POST appointments arrival':
        return _find(_appointments, id);
      case 'GET encounters ':
        return _find(_encounters, id);
      case 'GET encounters records':
        return {'items': _records[id] ?? <Object>[]};
      case 'POST encounters records':
        return _addRecord(id, body);
      case 'POST encounters completion':
        return _completeEncounter(id);
      case 'GET encounters nursing-procedures':
        return {'items': _procedures[id] ?? <Object>[]};
      case 'POST encounters nursing-procedures':
        return _addProcedure(id, body);
      case 'GET nursing procedures':
        return _woundDressing;
    }
    if (method == 'GET' && area == 'discovery' && path.endsWith('/slots')) {
      return {
        'items': [
          for (var d = 1; d <= 5; d++)
            for (final h in [6, 7, 9, 11]) _slot(d, h),
        ],
      };
    }
    if (method == 'GET' && area == 'facilities' && action == 'appointments') {
      return [
        for (final a in _appointments)
          {
            'id': a['id'],
            'status': a['status'],
            'startsAt': a['startsAt'],
            'endsAt': a['endsAt'],
            'family': a['family'],
            'mode': a['mode'],
            'providerName': a['providerName'],
            'subjectPublicId': (a['subject'] as Map)['publicId'],
          },
      ];
    }
    if (method == 'DELETE' && area == 'professionals' && parts.length == 7 && parts[5] == 'availability') {
      return _withdraw(parts[6]);
    }
    if (method == 'DELETE' && area == 'patients') {
      // DELETE /api/v1/patients/me/dependants/<id>
      return _removeDependant(parts.last);
    }
    return null;
  }

  // Actions ------------------------------------------------------------------------------------------------------

  /// Cuts a window into equal slots like the real server does, refusing the same bad input (422) and overlaps (409).
  Object? _publish(Map<String, Object?> body) {
    final start = DateTime.tryParse('${body['startsAt']}')?.toUtc();
    final end = DateTime.tryParse('${body['endsAt']}')?.toUtc();
    final minutes = body['slotMinutes'];
    if (start == null || end == null || minutes is! int || minutes < 10 || minutes > 120) return null;
    final now = DateTime.now().toUtc();
    final window = end.difference(start).inMinutes;
    final home = body['mode'] == 'HOME_VISIT';
    final equipment = body['equipmentModel'];
    if (window <= 0 ||
        window % minutes != 0 ||
        window ~/ minutes > 60 ||
        start.isBefore(now.add(const Duration(minutes: 30))) ||
        end.isAfter(now.add(const Duration(days: 60))) ||
        (home && equipment == null) ||
        (!home && equipment != null)) {
      return const _RuleViolation();
    }
    final created = <Map<String, Object?>>[];
    for (var at = start; at.isBefore(end); at = at.add(Duration(minutes: minutes))) {
      final next = at.add(Duration(minutes: minutes));
      for (final s in _published.where((s) => s['state'] == 'OPEN')) {
        final a = DateTime.parse('${s['startsAt']}');
        final b = DateTime.parse('${s['endsAt']}');
        if (at.isBefore(b) && next.isAfter(a)) return const _Conflict();
      }
      created.add({
        'id': _id('av'),
        'facilityId': body['facilityId'],
        'family': body['family'],
        'mode': body['mode'],
        'equipmentModel': equipment,
        'startsAt': _iso(at),
        'endsAt': _iso(next),
        'state': 'OPEN',
      });
    }
    _published.addAll(created);
    return _Created(created);
  }

  Object? _withdraw(String id) {
    final slot = _find(_published, id);
    if (slot == null) return null;
    if (slot['state'] == 'BOOKED') return const _Conflict();
    slot['state'] = 'WITHDRAWN';
    return const _NoContent();
  }

  List<Map<String, Object?>> _sorted(Iterable<Map<String, Object?>> items, String? status) {
    final list = items.where((a) => status == null || a['status'] == status).toList()
      ..sort((a, b) => (a['startsAt'] as String).compareTo(b['startsAt'] as String));
    return list;
  }

  /// The patient's own appointments, and those of the dependant.
  List<Map<String, Object?>> _mine(String? status) => _sorted(
    _appointments.where((a) {
      final id = (a['subject'] as Map)['publicId'];
      return id == _patientId || id == 'PTZ-3H8N2-VB6C1';
    }),
    status,
  );

  List<Map<String, Object?>> _assigned(String? status) => _sorted(_appointments, status);

  Object? _book(Map<String, Object?> body) {
    final slot = _slots[body['slotId']];
    if (slot == null) return null;
    final dependantId = body['dependantId'];
    final dependant = dependantId == null ? null : _find(_dependants, '$dependantId');
    final start = DateTime.parse(slot['startsAt']! as String);
    final created = _appointment(
      _id('a'),
      'PENDING_PROVIDER',
      start,
      subject: dependant == null ? null : dependant['patientId']! as String,
    );
    _appointments.add(created);
    _notifications.insert(
      0,
      _note(_id('n'), 'APPOINTMENT_REQUESTED', '${created['id']}', DateTime.now().toUtc(), read: false),
    );
    return _Created(created);
  }

  Object? _reschedule(String id, Map<String, Object?> body) {
    final old = _find(_appointments, id);
    final slot = _slots[body['slotId']];
    if (old == null || slot == null) return null;
    old['status'] = 'CANCELLED';
    old['statusReason'] = 'PATIENT_RESCHEDULE';
    final created = _appointment(
      _id('a'),
      'PENDING_PROVIDER',
      DateTime.parse(slot['startsAt']! as String),
      subject: (old['subject'] as Map)['publicId'] as String,
    );
    _appointments.add(created);
    _notifications.insert(
      0,
      _note(_id('n'), 'APPOINTMENT_RESCHEDULED', '${created['id']}', DateTime.now().toUtc(), read: false),
    );
    return _Created(created);
  }

  Object? _setStatus(String id, String status, {String? reason}) {
    final a = _find(_appointments, id);
    if (a == null) return null;
    a['status'] = status;
    if (reason != null) a['statusReason'] = reason;
    return a;
  }

  Object? _addDependant(Map<String, Object?> body) {
    final created = {
      'id': _id('d'),
      'patientId': 'PTZ-${_code()}-${_code()}',
      'relationship': body['relationship'] ?? 'CHILD',
      'validUntil': '${DateTime.now().year + 5}-12-31',
      'inForce': true,
    };
    _dependants.add(created);
    return _Created(created);
  }

  Object? _removeDependant(String id) {
    final d = _find(_dependants, id);
    if (d == null) return null;
    d['inForce'] = false;
    return d;
  }

  String _code() {
    const letters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    return List.generate(5, (_) => letters[_random.nextInt(letters.length)]).join();
  }

  Object? _setConsent(Map<String, Object?> body) {
    final purpose = '${body['purpose']}';
    _consents[purpose] = {
      'purpose': purpose,
      'status': body['granted'] == true ? 'GRANTED' : 'WITHDRAWN',
      if (body['granted'] == true) 'noticeVersion': body['noticeVersion'] ?? '2026-1',
    };
    return _consents.values.toList();
  }

  Object? _startEncounter(String appointmentId) {
    final a = _find(_appointments, appointmentId);
    if (a == null) return null;
    for (final e in _encounters) {
      if (e['appointmentId'] == appointmentId) return e;
    }
    final created = {
      'id': _id('e'),
      'appointmentId': appointmentId,
      'status': 'IN_PROGRESS',
      'startedAt': _iso(DateTime.now()),
      'family': a['family'],
      'mode': a['mode'],
      'providerName': _providerName,
      'facilityId': 'fac-1',
      'subject': a['subject'],
    };
    _encounters.add(created);
    _records['${created['id']}'] = [];
    _procedures['${created['id']}'] = [];
    return _Created(created);
  }

  Object? _addRecord(String encounterId, Map<String, Object?> body) {
    final list = _records[encounterId];
    if (list == null) return null;
    final created = {
      'id': _id('r'),
      'type': body['type'] ?? 'NOTE',
      'body': body['body'] ?? '',
      'authorName': _providerName,
      'amendsRecordId': ?body['amendsRecordId'],
      'signedAt': _iso(DateTime.now()),
    };
    list.add(created);
    return _Created(created);
  }

  Object? _openPayment(Map<String, Object?> body) {
    final a = _find(_appointments, '${body['appointmentId']}');
    if (a == null || body.length != 1) return null;
    if (a['status'] != 'AWAITING_PAYMENT') return const _RuleViolation();
    final id = _id('pay');
    final payment = {
      'id': id,
      'appointmentId': a['id'],
      'status': 'PENDING',
      'invoiceNumber': 'INV-2026-${_next.toString().padLeft(6, '0')}',
      'amounts': a['price'],
      'provider': 'MOBILE_MONEY',
      'expiresAt': _iso(_in(const Duration(minutes: 30))),
      'createdAt': _iso(DateTime.now()),
      'refundedAmount': 0,
      'refundState': 'NONE',
      'disputed': false,
      'refunds': <Object>[],
    };
    _payments[id] = payment;
    return _Created(payment);
  }

  /// The second read settles the payment, as the provider's callback would.
  Object? _readPayment(String id) {
    final p = _payments[id];
    if (p == null) return null;
    final reads = _paymentReads[id] = (_paymentReads[id] ?? 0) + 1;
    if (reads >= 2 && p['status'] == 'PENDING') {
      p['status'] = 'SUCCEEDED';
      p['settledAt'] = _iso(DateTime.now());
      _setStatus('${p['appointmentId']}', 'CONFIRMED');
    }
    return p;
  }

  Object? _issuePrescription(String encounterId, Map<String, Object?> body) {
    final e = _find(_encounters, encounterId);
    final items = body['items'];
    if (e == null || items is! List || items.isEmpty || body['confirmsNoControlledMedicine'] != true) return null;
    if (e['status'] != 'IN_PROGRESS') return const _RuleViolation();
    final created = _prescription(_id('rx'), encounterId)..['items'] = items;
    _prescriptions.insert(0, created);
    return _Created(created);
  }

  Object? _cancelPrescription(String id, Map<String, Object?> body) {
    final p = _find(_prescriptions, id);
    if (p == null) return null;
    const allowed = {'ENTERED_IN_ERROR', 'CLINICAL_CHANGE', 'PATIENT_REQUEST'};
    if (!allowed.contains(body['reason'])) return null;
    if (p['status'] != 'ACTIVE') return const _Conflict();
    p['status'] = 'CANCELLED';
    p['cancelledAt'] = _iso(DateTime.now());
    p['cancellationReason'] = body['reason'];
    return p;
  }

  Object? _completeEncounter(String id) {
    final e = _find(_encounters, id);
    if (e == null) return null;
    e['status'] = 'COMPLETED';
    e['completedAt'] = _iso(DateTime.now());
    final a = _find(_appointments, '${e['appointmentId']}');
    if (a != null) a['status'] = 'COMPLETED';
    return e;
  }

  Object? _addProcedure(String encounterId, Map<String, Object?> body) {
    final list = _procedures[encounterId];
    if (list == null) return null;
    final created = {
      'id': _id('p'),
      'procedureCode': body['procedureCode'] ?? 'WOUND_DRESSING',
      'procedureVersion': 1,
      'outcome': body['outcome'] ?? 'PERFORMED',
      'note': body['note'] ?? '',
      'authorName': _providerName,
      'signedAt': _iso(DateTime.now()),
    };
    list.add(created);
    return _Created(created);
  }

  // Catalogues ---------------------------------------------------------------------------------------------------

  static const _names = ['Dr Amina Mushi', 'Dr Baraka Mwakyusa', 'Nurse Neema Lyimo', 'Dr Fatuma Said'];
  static const _professions = ['MEDICAL_PRACTITIONER', 'MEDICAL_PRACTITIONER', 'NURSE', 'DENTIST'];
  static const _roles = ['Physician', 'Paediatrician', 'Nurse in charge', 'Dentist'];
  static const _facilityNames = ['Mikocheni Clinic', 'Msasani Hospital', 'Kinondoni Dispensary', 'Oyster Dental'];
  static const _types = ['CLINIC', 'HOSPITAL', 'DISPENSARY', 'CLINIC'];

  Map<String, Object?> get _providers => {
    'searchedRadiusKm': 5,
    'expanded': false,
    'items': [
      for (var i = 0; i < 4; i++)
        {
          'providerId': 'prov-$i',
          'displayName': _names[i],
          'profession': _professions[i],
          'roleAtFacility': _roles[i],
          'facility': {
            'id': 'fac-$i',
            'name': _facilityNames[i],
            'type': _types[i],
            'addressText': 'Dar es Salaam',
            'distanceKm': 1.2 + i * 1.7,
            'openNow': i != 2,
          },
        },
    ],
  };

  Map<String, Object?> get _facilities => {
    'searchedRadiusKm': 5,
    'expanded': false,
    'items': [
      for (var i = 0; i < 4; i++)
        {
          'id': 'fac-$i',
          'name': _facilityNames[i],
          'type': _types[i],
          'addressText': i == 0 ? _facilityAddress : 'Dar es Salaam',
          'distanceKm': 1.2 + i * 1.7,
          'openNow': i != 2,
          'services': [
            {
              'family': 'CONSULTATION',
              'modes': ['FACILITY', 'TELE_CONSULT'],
            },
            if (i.isEven)
              {
                'family': 'NURSING',
                'modes': ['FACILITY', 'HOME_VISIT'],
              },
          ],
        },
    ],
  };

  static const _woundDressing = {
    'code': 'WOUND_DRESSING',
    'version': 1,
    'name': 'Wound dressing',
    'summary': 'Clean and dress a minor wound.',
    'expectedMinutes': 20,
    'requiresPrescription': false,
    'requiresReferral': false,
    'prerequisites': 'The wound is not deeper than the skin layers.',
    'exclusionCriteria': 'Deep, bleeding or infected wounds are referred to a doctor.',
    'escalationInstructions': 'Escalate if there is heavy bleeding, pus or fever.',
    'infectionPrevention': 'Wash hands and wear clean gloves.',
    'wasteDisposal': 'Dispose of used dressings in the clinical waste bin.',
    'postProcedureInstructions': 'Keep the dressing dry for 24 hours.',
    'items': [
      {'name': 'Sterile dressing pack', 'kind': 'CONSUMABLE', 'responsible': 'PROVIDER'},
      {'name': 'Own prescribed ointment', 'kind': 'MEDICINE', 'responsible': 'PATIENT'},
    ],
  };
}

/// A 204 answer.
class _RuleViolation {
  const _RuleViolation();
}

class _Conflict {
  const _Conflict();
}

class _NoContent {
  const _NoContent();
}

/// A 201 answer: something was created.
class _Created {
  const _Created(this.value);
  final Object value;
}
