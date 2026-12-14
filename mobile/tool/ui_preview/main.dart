// A development preview of the app with invented sample data, to look at the screens on an emulator or in a
// browser without a backend. It is not part of the app (it lives outside lib/ and is never built into a release):
//
//     flutter run -d <device> -t tool/ui_preview/main.dart
//
// Every name, number and address below is made up. The app's own code runs unchanged; only the network is replaced
// by canned answers, so the repositories, error mapping and screens are the real ones.
import 'dart:convert';

import 'package:afya_hub/app/afya_root.dart';
import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/core/config/app_config.dart';
import 'package:afya_hub/core/network/api_client.dart';
import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/token_store.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/discovery_repository.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

const _config = AppConfig(
  apiBaseUrl: 'https://api.preview.invalid',
  issuer: 'https://id.preview.invalid/realms/afya',
  clientId: 'afya-mobile',
  redirectUrl: 'tz.healthcare.afya_hub:/oauthredirect',
  privacyNoticeVersion: '2026-1',
);

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> accessToken({bool forceRefresh = false}) async => 'preview';

  @override
  Future<void> sessionExpired() async {}
}

class _Store implements TokenStore {
  @override
  // flutter build ... --dart-define=PREVIEW_SIGNED_OUT=true shows the welcome screen instead of the signed-in area.
  Future<AuthTokens?> read() async =>
      const bool.fromEnvironment('PREVIEW_SIGNED_OUT') ? null : const AuthTokens(accessToken: 'preview');

  @override
  Future<void> write(AuthTokens tokens) async {}

  @override
  Future<void> clear() async {}
}

class _Gateway implements AuthGateway {
  @override
  Future<AuthTokens> signIn() async => const AuthTokens(accessToken: 'preview');

  @override
  Future<AuthTokens?> refresh(String refreshToken) async => const AuthTokens(accessToken: 'preview');

  @override
  Future<void> endSession(String? idToken) async {}
}

class _Place implements LocationService {
  @override
  Future<LocationResult> currentPlace() async => const LocationResult(LocationOutcome.ok, SearchPlace(-6.7924, 39.2083));
}

String _iso(Duration fromNow) => DateTime.now().toUtc().add(fromNow).toIso8601String();

Map<String, Object?> _appointment(String id, String status, Duration at, {String mode = 'FACILITY'}) => {
      'id': id,
      'status': status,
      'startsAt': _iso(at),
      'endsAt': _iso(at + const Duration(minutes: 30)),
      'family': 'CONSULTATION',
      'mode': mode,
      'providerId': 'prov-1',
      'providerName': 'Dr Amina Mushi',
      'facilityId': 'fac-1',
      'facilityName': 'Mikocheni Clinic',
      'facilityAddress': 'Mikocheni B, Dar es Salaam',
      'subject': {'publicId': 'PTZ-7K2M9-QX4R8'},
    };

Map<String, Object?> _slot(String id, Duration at) => {
      'id': id,
      'facilityId': 'fac-1',
      'facilityName': 'Mikocheni Clinic',
      'family': 'CONSULTATION',
      'mode': 'FACILITY',
      'startsAt': _iso(at),
      'endsAt': _iso(at + const Duration(minutes: 30)),
    };

Object? _route(String method, String path) {
  switch ('$method $path') {
    case 'GET /api/v1/users/me':
      return {'id': 'u1', 'status': 'ACTIVE', 'roles': <String>[]};
    case 'GET /api/v1/patients/me':
      return {'patientId': 'PTZ-7K2M9-QX4R8', 'preferredLanguage': 'sw', 'status': 'ACTIVE'};
    case 'GET /api/v1/notifications':
      return {
        'unread': 2,
        'items': [
          {'id': 'n1', 'kind': 'APPOINTMENT_CONFIRMED', 'subjectId': 'a1', 'createdAt': _iso(const Duration(hours: -2)), 'read': false},
          {'id': 'n2', 'kind': 'APPOINTMENT_REMINDER', 'subjectId': 'a1', 'createdAt': _iso(const Duration(hours: -1)), 'read': false},
          {'id': 'n3', 'kind': 'APPOINTMENT_CANCELLED', 'subjectId': 'a2', 'createdAt': _iso(const Duration(days: -3)), 'read': true},
        ],
      };
    case 'GET /api/v1/appointments':
      return [
        _appointment('a1', 'CONFIRMED', const Duration(days: 1, hours: 2)),
        _appointment('a3', 'PENDING_PROVIDER', const Duration(days: 4)),
        _appointment('a2', 'CANCELLED', const Duration(days: -3)),
        _appointment('a4', 'COMPLETED', const Duration(days: -10)),
      ];
    case 'GET /api/v1/patients/me/dependants':
      return [
        {'id': 'd1', 'patientId': 'PTZ-3H8N2-VB6C1', 'relationship': 'CHILD', 'validUntil': '2031-05-01', 'inForce': true},
      ];
    case 'GET /api/v1/patients/me/consents':
      return [
        {'purpose': 'NOTIFICATIONS', 'status': 'GRANTED', 'noticeVersion': '2026-1'},
      ];
    case 'GET /api/v1/patients/me/identity':
      return {'legalName': 'Neema Joseph Kileo', 'dateOfBirth': '1991-03-14', 'phone': '+255712000111'};
    case 'GET /api/v1/discovery/providers':
      return {
        'searchedRadiusKm': 5,
        'expanded': false,
        'items': [
          for (var i = 0; i < 4; i++)
            {
              'providerId': 'prov-$i',
              'displayName': ['Dr Amina Mushi', 'Dr Baraka Mwakyusa', 'Nurse Neema Lyimo', 'Dr Fatuma Said'][i],
              'profession': ['MEDICAL_PRACTITIONER', 'MEDICAL_PRACTITIONER', 'NURSE', 'DENTIST'][i],
              'roleAtFacility': ['Physician', 'Paediatrician', 'Nurse in charge', 'Dentist'][i],
              'facility': {
                'id': 'fac-$i',
                'name': ['Mikocheni Clinic', 'Msasani Hospital', 'Kinondoni Dispensary', 'Oyster Dental'][i],
                'type': ['CLINIC', 'HOSPITAL', 'DISPENSARY', 'CLINIC'][i],
                'addressText': 'Dar es Salaam',
                'distanceKm': 1.2 + i * 1.7,
                'openNow': i != 2,
              },
            },
        ],
      };
    case 'GET /api/v1/discovery/facilities':
      return {
        'searchedRadiusKm': 5,
        'expanded': false,
        'items': [
          {
            'id': 'fac-0',
            'name': 'Mikocheni Clinic',
            'type': 'CLINIC',
            'addressText': 'Mikocheni B, Dar es Salaam',
            'distanceKm': 1.2,
            'openNow': true,
            'services': [
              {'family': 'CONSULTATION', 'modes': ['FACILITY', 'TELE_CONSULT']},
              {'family': 'NURSING', 'modes': ['FACILITY', 'HOME_VISIT']},
            ],
          },
        ],
      };
    case 'GET /api/v1/patients/me/encounters':
      return [
        {
          'id': 'e1',
          'appointmentId': 'a4',
          'status': 'COMPLETED',
          'startedAt': _iso(const Duration(days: -10)),
          'completedAt': _iso(const Duration(days: -10, minutes: 25)),
          'family': 'CONSULTATION',
          'mode': 'FACILITY',
          'providerName': 'Dr Amina Mushi',
          'facilityId': 'fac-1',
          'subject': {'publicId': 'PTZ-7K2M9-QX4R8'},
        },
      ];
    case 'GET /api/v1/encounters/e1':
      return {
        'id': 'e1',
        'appointmentId': 'a4',
        'status': 'COMPLETED',
        'startedAt': _iso(const Duration(days: -10)),
        'completedAt': _iso(const Duration(days: -10, minutes: 25)),
        'family': 'CONSULTATION',
        'mode': 'FACILITY',
        'providerName': 'Dr Amina Mushi',
        'facilityId': 'fac-1',
        'subject': {'publicId': 'PTZ-7K2M9-QX4R8'},
      };
    case 'GET /api/v1/encounters/e1/records':
      return {
        'items': [
          {
            'id': 'r1',
            'type': 'ASSESSMENT',
            'body': 'Mild seasonal allergy. BP 118/76, pulse 72.\nNo red flags.',
            'authorName': 'Dr Amina Mushi',
            'signedAt': _iso(const Duration(days: -10, minutes: 20)),
          },
          {
            'id': 'r2',
            'type': 'ADVICE',
            'body': 'Rest, fluids, return if symptoms last more than a week.',
            'authorName': 'Dr Amina Mushi',
            'signedAt': _iso(const Duration(days: -10, minutes: 22)),
          },
        ],
      };
    case 'GET /api/v1/encounters/e1/nursing-procedures':
      return {'items': <Object>[]};
    case 'GET /api/v1/nursing/procedures':
      return [
        {
          'code': 'WOUND_DRESSING',
          'version': 1,
          'name': 'Wound dressing',
          'summary': 'Clean and dress a minor wound.',
          'expectedMinutes': 20,
          'requiresPrescription': false,
          'requiresReferral': false,
          'prerequisites': 'Wound is not deeper than the skin layers.',
          'postProcedureInstructions': 'Keep the dressing dry for 24 hours.',
          'items': [
            {'name': 'Sterile dressing pack', 'kind': 'CONSUMABLE', 'responsible': 'PROVIDER'},
          ],
        },
      ];
    case 'GET /api/v1/public/emergency-guidance':
      return {
        'title': 'In an emergency',
        'message': 'Call the national emergency number now.',
        'steps': ['Stay calm.', 'Call for help.', 'Do not move an injured person unless they are in danger.'],
        'disclaimer': 'This is general guidance, not medical advice.',
        'reviewStatus': 'APPROVED',
        'emergencyNumber': '114',
      };
  }
  if (method == 'GET' && path.startsWith('/api/v1/appointments/')) {
    return _appointment(path.split('/').last, 'CONFIRMED', const Duration(days: 1, hours: 2));
  }
  if (method == 'GET' && path.endsWith('/slots')) {
    return {
      'items': [
        for (var d = 1; d <= 5; d++)
          for (final h in [6, 7, 9, 11]) _slot('s$d$h', Duration(days: d, hours: h - DateTime.now().toUtc().hour)),
      ],
    };
  }
  if (method == 'POST' && path == '/api/v1/appointments') {
    return _appointment('new', 'PENDING_PROVIDER', const Duration(days: 1, hours: 4));
  }
  return null;
}

final http.Client _client = MockClient((request) async {
  await Future<void>.delayed(const Duration(milliseconds: 350));
  final body = _route(request.method, request.url.path);
  if (body == null) {
    return http.Response(jsonEncode({'status': 404}), 404, headers: {'content-type': 'application/json'});
  }
  return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final overrides = <Override>[
    appConfigProvider.overrideWithValue(_config),
    sessionManagerProvider.overrideWithValue(SessionManager(gateway: _Gateway(), store: _Store())),
    apiClientProvider.overrideWithValue(ApiClient(config: _config, httpClient: _client, tokens: _Tokens())),
    locationServiceProvider.overrideWithValue(_Place()),
  ];
  runApp(ProviderScope(retry: (count, error) => null, overrides: overrides, child: const AfyaRoot()));
}
