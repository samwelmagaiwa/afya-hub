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
  final _slots = <String, Map<String, Object?>>{};
  final _published = <Map<String, Object?>>[];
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

  static Map<String, Object?> _decode(String text) {
    final value = jsonDecode(text);
    return value is Map<String, Object?> ? value : <String, Object?>{};
  }

  static http.Response _json(Object body, [int status = 200]) {
    return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});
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

  void _seed() {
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

  Object? _route(String method, String path, Map<String, String> query, Map<String, Object?> body) {
    final key = '$method $path';
    switch (key) {
      case 'GET /api/v1/users/me':
        return {
          'id': 'u1',
          'status': 'ACTIVE',
          'roles': [if (_isPatient) 'PATIENT', if (_isProfessional) 'PROFESSIONAL'],
        };
      case 'GET /api/v1/patients/me':
        return _isPatient ? {'patientId': _patientId, 'preferredLanguage': 'sw', 'status': 'ACTIVE'} : null;
      case 'POST /api/v1/patients/me':
        _registeredPatient = true;
        return _Created({
          'patientId': _patientId,
          'preferredLanguage': body['preferredLanguage'] ?? 'sw',
          'status': 'ACTIVE',
        });
      case 'GET /api/v1/patients/me/identity':
        return {'legalName': 'Neema Joseph Kileo', 'dateOfBirth': '1991-03-14', 'phone': '+255712000111'};
      case 'GET /api/v1/professionals/me':
        return _isProfessional ? _professional : null;
      case 'POST /api/v1/professional-registry/lookups':
        return {'lookupId': _id('lk'), 'outcome': 'NOT_AUTHORIZED', 'expiresAt': _iso(_in(const Duration(hours: 24)))};
      case 'POST /api/v1/professionals/submissions':
        _applied = true;
        return _Created({..._verified, 'status': 'SUBMITTED', 'bookable': false, 'statusLabel': 'Submitted'});
      case 'GET /api/v1/facilities/mine':
        return role == MockRole.professional || role == MockRole.both ? [_facility] : <Object>[];
      case 'POST /api/v1/facilities':
        return {..._facility, 'id': _id('fac-'), 'status': 'SUBMITTED', 'operational': false};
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
      case 'GET appointments ':
        return _find(_appointments, id);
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
