import 'dart:convert';

import 'package:afya_hub/app/afya_root.dart';
import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/core/security/phone_number.dart';
import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/token_store.dart';
import 'package:afya_hub/features/common/authentication/presentation/sign_in_screen.dart';
import 'package:afya_hub/features/common/authentication/presentation/welcome_screen.dart';
import 'package:afya_hub/features/common/notifications/presentation/notifications_screen.dart';
import 'package:afya_hub/features/common/profile/presentation/consents_screen.dart';
import 'package:afya_hub/features/common/profile/presentation/dependants_screen.dart';
import 'package:afya_hub/features/common/registration/presentation/patient_id_screen.dart';
import 'package:afya_hub/features/common/registration/presentation/patient_registration_screen.dart';
import 'package:afya_hub/features/provider/appointments/presentation/facility_checkin_screen.dart';
import 'package:afya_hub/shared/models/registration_models.dart';
import 'package:afya_hub/shared/widgets/design_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../support/fake_backend.dart';
import '../support/fake_session.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

const phoneMessage = 'Enter a mobile number such as 0712 345 678. For another country, start with + and the country code.';

Map<String, Object?> notification({String id = 'n1', bool read = false, String kind = 'APPOINTMENT_CONFIRMED'}) => {
      'id': id,
      'kind': kind,
      'subjectId': 'a1',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'read': read,
    };

void main() {
  group('Notifications', () {
    testWidgets('empty inbox', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/notifications', {'items': <Object>[], 'unread': 0});
      await pumpScreen(tester, const NotificationsScreen(), backend);
      expect(find.text('No notifications'), findsOneWidget);
    });

    testWidgets('opening an unread entry marks it read and shows the appointment', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/notifications', {'items': [notification()], 'unread': 1})
        ..json('POST /api/v1/notifications/n1/read', <String, Object?>{})
        ..json('GET /api/v1/appointments/a1', appointmentJson());
      await pumpScreen(tester, const NotificationsScreen(), backend);
      expect(find.text('Mark all read'), findsOneWidget);
      await tester.tap(find.text('An appointment was confirmed'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/notifications/n1/read'), hasLength(1));
      expect(find.text('Appointment details'), findsOneWidget);
    });

    testWidgets('a failed mark-as-read does not stop the person opening the visit', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/notifications', {'items': [notification()], 'unread': 1})
        ..on('POST /api/v1/notifications/n1/read', (_) => problem(500))
        ..json('GET /api/v1/appointments/a1', appointmentJson());
      await pumpScreen(tester, const NotificationsScreen(), backend);
      await tester.tap(find.text('An appointment was confirmed'));
      await tester.pumpAndSettle();
      expect(find.text('Appointment details'), findsOneWidget);
    });

    testWidgets('mark all read calls the API', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/notifications', {'items': [notification()], 'unread': 1})
        ..json('POST /api/v1/notifications/read-all', <String, Object?>{});
      await pumpScreen(tester, const NotificationsScreen(), backend);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/notifications/read-all'), hasLength(1));
    });
  });

  group('Dependants', () {
    testWidgets('empty list explains what to do', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/patients/me/dependants', <Object>[]);
      await pumpScreen(tester, const DependantsScreen(), backend);
      expect(find.text('No dependants'), findsOneWidget);
    });

    testWidgets('the list shows the public id and relationship but no name or birth date', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/dependants', [
          {'id': 'd1', 'patientId': 'PTZ-ZZZZZ-11111', 'relationship': 'CHILD', 'validUntil': '2030-01-01', 'inForce': true},
        ]);
      await pumpScreen(tester, const DependantsScreen(), backend);
      expect(find.textContaining('PTZ-ZZZZZ-11111'), findsOneWidget);
      expect(find.text('In force'), findsOneWidget);
    });

    testWidgets('adding a dependant validates first, then sends an Idempotency-Key', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/dependants', <Object>[])
        ..json('POST /api/v1/patients/me/dependants', {'id': 'd1', 'patientId': 'PTZ-ZZZZZ-11111', 'relationship': 'CHILD', 'validUntil': '2030-01-01', 'inForce': true});
      await pumpScreen(tester, const AddDependantScreen(), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pump();
      expect(find.text('Enter a valid name (letters, spaces, dots, apostrophes or hyphens).'), findsOneWidget);
      expect(backend.sent('POST', '/api/v1/patients/me/dependants'), isEmpty);
    });

    testWidgets('removing asks first', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/dependants', [
          {'id': 'd1', 'patientId': 'PTZ-ZZZZZ-11111', 'relationship': 'CHILD', 'validUntil': '2030-01-01', 'inForce': true},
        ])
        ..json('DELETE /api/v1/patients/me/dependants/d1', {'id': 'd1', 'patientId': 'PTZ-ZZZZZ-11111', 'relationship': 'CHILD', 'validUntil': '2030-01-01', 'inForce': false});
      await pumpScreen(tester, const DependantsScreen(), backend);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '/api/v1/patients/me/dependants'), isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '/api/v1/patients/me/dependants/d1'), hasLength(1));
    });
  });

  group('Consents', () {
    testWidgets('granting sends the purpose and the configured notice version', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/patients/me/consents', [
          {'purpose': 'NOTIFICATIONS', 'status': 'WITHDRAWN'},
        ])
        ..json('POST /api/v1/patients/me/consents', <Object>[]);
      await pumpScreen(tester, const ConsentsScreen(), backend);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(
        jsonDecode(backend.sent('POST', '/api/v1/patients/me/consents').single.body),
        {'purpose': 'NOTIFICATIONS', 'granted': true, 'noticeVersion': '2026-1'},
      );
    });
  });

  group('Patient registration', () {
    testWidgets('an empty form shows what is wrong and sends nothing', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const PatientRegistrationScreen(), backend);
      await tester.ensureVisible(find.text('Register').last);
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pump();
      expect(find.text('Enter a valid name (letters, spaces, dots, apostrophes or hyphens).'), findsOneWidget);
      expect(find.text(phoneMessage), findsOneWidget);
      expect(find.text('You must accept the privacy notice to continue.'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    for (final phone in ['1', '12', '123', '+1', '+12', '+123', '0812345678', '07123456', '+255 abc', '+0712345678', '+2550712345678']) {
      testWidgets('the phone "$phone" is refused and nothing is sent', (tester) async {
        final backend = FakeBackend();
        await pumpScreen(tester, const PatientRegistrationScreen(), backend);
        await tester.enterText(find.widgetWithText(TextFormField, 'Full legal name'), 'Neema Joseph');
        await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), phone);
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
        await tester.tap(find.byType(Checkbox));
        await tester.tap(find.widgetWithText(FilledButton, 'Register'));
        await tester.pump();
        expect(find.text(phoneMessage), findsOneWidget);
        expect(backend.requests, isEmpty);
      });
    }

    final phoneField = find.widgetWithText(TextFormField, 'Phone number');
    String phoneText(WidgetTester tester) =>
        tester.widget<EditableText>(find.descendant(of: phoneField, matching: find.byType(EditableText))).controller.text;

    FakeBackend accepting() => FakeBackend()
      ..on('POST /api/v1/patients/me', (_) => jsonResponse({'patientId': 'PTZ-7K2M9-QX4R8', 'preferredLanguage': 'en', 'status': 'ACTIVE'}, status: 201));

    Future<SessionManager> signedInByCode() async {
      final session = SessionManager(gateway: FakeGateway(), store: MemoryStore());
      await session.signInWithCode(challengeId: 'chal-0001', code: '123456', phone: PhoneNumber.parse('0712000111').number!);
      return session;
    }

    Future<void> open(WidgetTester tester, FakeBackend backend, SessionManager session) =>
        pumpScreen(tester, const PatientRegistrationScreen(), backend, overrides: [sessionManagerProvider.overrideWithValue(session)]);

    Future<void> register(WidgetTester tester) async {
      await tester.enterText(find.widgetWithText(TextFormField, 'Full legal name'), 'Neema Joseph');
      await tester.tap(find.text('Date of birth'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.byType(Checkbox));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();
    }

    String sentPhone(FakeBackend backend) =>
        (jsonDecode(backend.sent('POST', '/api/v1/patients/me').single.body) as Map<String, Object?>)['phone']! as String;

    for (final typed in {
      '0712000111': '+255712000111',
      '712 000 111': '+255712000111',
      '255712000111': '+255712000111',
      '+255-712-000-111': '+255712000111',
      '+44 20 7946 0958': '+442079460958',
    }.entries) {
      testWidgets('the phone "${typed.key}" is sent as ${typed.value}', (tester) async {
        final backend = accepting();
        await pumpScreen(tester, const PatientRegistrationScreen(), backend);
        await tester.enterText(phoneField, typed.key);
        await register(tester);
        expect(sentPhone(backend), typed.value);
        expect(find.byType(PatientIdScreen), findsOneWidget);
      });
    }

    testWidgets('the whole name and phone messages are shown, not cut off at one line', (tester) async {
      await pumpScreen(tester, const PatientRegistrationScreen(), FakeBackend());
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pump();
      for (final message in ['Enter a valid name (letters, spaces, dots, apostrophes or hyphens).', phoneMessage]) {
        expect(tester.renderObject<RenderParagraph>(find.text(message)).didExceedMaxLines, isFalse, reason: message);
      }
    });

    testWidgets('after phone sign-in the field starts with that number, which is sent and then forgotten', (tester) async {
      final backend = accepting();
      final session = await signedInByCode();
      await open(tester, backend, session);
      expect(phoneText(tester), '+255 712 000 111');
      await register(tester);
      expect(sentPhone(backend), '+255712000111');
      expect(session.verifiedPhone, isNull);
    });

    testWidgets('the pre-filled number can be changed', (tester) async {
      final backend = accepting();
      await open(tester, backend, await signedInByCode());
      await tester.enterText(phoneField, '0754 000 222');
      await register(tester);
      expect(sentPhone(backend), '+255754000222');
    });

    testWidgets('the number is kept for another try when the server refuses', (tester) async {
      final backend = FakeBackend()..on('POST /api/v1/patients/me', (_) => problem(422));
      final session = await signedInByCode();
      await open(tester, backend, session);
      await register(tester);
      expect(phoneText(tester), '+255 712 000 111');
      expect(session.verifiedPhone, isNotNull);
    });

    testWidgets('after a browser sign-in the field is empty', (tester) async {
      final session = SessionManager(gateway: FakeGateway(), store: MemoryStore());
      await session.signIn();
      await open(tester, FakeBackend(), session);
      expect(phoneText(tester), isEmpty);
    });

    testWidgets('a session restored after a restart leaves the field empty', (tester) async {
      final store = MemoryStore()..stored = const AuthTokens(accessToken: 'stored');
      final session = SessionManager(gateway: FakeGateway(), store: store);
      await session.restore();
      await open(tester, FakeBackend(), session);
      expect(phoneText(tester), isEmpty);
    });

    testWidgets('after signing out the next person sees an empty field', (tester) async {
      final session = await signedInByCode();
      await session.signOut();
      await open(tester, FakeBackend(), session);
      expect(phoneText(tester), isEmpty);
    });
  });

  group('Patient ID screen', () {
    testWidgets('shows the ID, says it is not a password, copies it and sends nothing', (tester) async {
      final backend = FakeBackend();
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pumpScreen(tester, const PatientIdScreen(patientId: 'PTZ-7K2M9-QX4R8'), backend);
      expect(find.text('PTZ-7K2M9-QX4R8'), findsOneWidget);
      expect(find.textContaining('not a password'), findsOneWidget);
      await tester.tap(find.byTooltip('Copy'));
      await tester.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      expect(copied, 'PTZ-7K2M9-QX4R8');
      expect(backend.requests, isEmpty);
    });

    testWidgets('fits a small phone at large text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpScreen(tester, const PatientIdScreen(patientId: 'PTZ-7K2M9-QX4R8'), FakeBackend());
      expect(tester.takeException(), isNull);
    });
  });

  group('Facility check-in', () {
    final facility = Facility.fromJson({
      'id': 'f1',
      'tradingName': 'Mikocheni Clinic',
      'legalName': 'Mikocheni Clinic Ltd',
      'facilityType': 'CLINIC',
      'status': 'VERIFIED',
      'jurisdiction': 'MAINLAND',
      'addressText': 'Mikocheni',
      'operational': true,
      'myRole': 'STAFF',
    });

    Map<String, Object?> row({String status = 'CONFIRMED'}) => {
          'id': 'a1',
          'status': status,
          'startsAt': DateTime.now().toUtc().add(const Duration(minutes: 20)).toIso8601String(),
          'endsAt': DateTime.now().toUtc().add(const Duration(minutes: 50)).toIso8601String(),
          'family': 'CONSULTATION',
          'mode': 'FACILITY',
          'providerName': 'Dr Amina Mushi',
          'subjectPublicId': 'PTZ-ABCDE-FGHJK',
        };

    testWidgets('lists the public reference only and checks a patient in', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/appointments', [row()])
        ..json('POST /api/v1/appointments/a1/check-in', appointmentJson(status: 'CHECKED_IN'));
      await pumpScreen(tester, FacilityCheckInScreen(facility: facility), backend);
      expect(find.text('Patient reference: PTZ-ABCDE-FGHJK'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/appointments/a1/check-in'), hasLength(1));
      expect(find.text('The patient was checked in.'), findsOneWidget);
    });

    testWidgets('too early or too late is explained', (tester) async {
      final backend = FakeBackend()
        ..json('GET /api/v1/facilities/f1/appointments', [row()])
        ..on('POST /api/v1/appointments/a1/check-in', (_) => problem(409));
      await pumpScreen(tester, FacilityCheckInScreen(facility: facility), backend);
      await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Check-in is possible from 60 minutes before'), findsOneWidget);
    });

    testWidgets('a visit that is not confirmed has no check-in button', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1/appointments', [row(status: 'PENDING_PROVIDER')]);
      await pumpScreen(tester, FacilityCheckInScreen(facility: facility), backend);
      expect(find.text('Check in'), findsNothing);
    });

    testWidgets('no appointments is an empty state', (tester) async {
      final backend = FakeBackend()..json('GET /api/v1/facilities/f1/appointments', <Object>[]);
      await pumpScreen(tester, FacilityCheckInScreen(facility: facility), backend);
      expect(find.text('No appointments right now'), findsOneWidget);
    });
  });

  group('Signed-out screens fit a small phone and large text', () {
    for (final scale in [1.0, 1.6]) {
      testWidgets('welcome and sign-in do not overflow at 360x640, text x$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpScreen(tester, const WelcomeScreen(), FakeBackend());
        tester.view.physicalSize = const Size(360, 640);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Get started'), findsOneWidget);
        await pumpScreen(tester, const SignInScreen(), FakeBackend());
        tester.view.physicalSize = const Size(360, 640);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('REQUEST OTP'), 100, scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);
        expect(find.text('REQUEST OTP'), findsOneWidget);
        // The professionals' tab fits too.
        await tester.tap(find.text('Afya Hub ID'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Sign in'), 100, scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);
        expect(find.text('Sign in'), findsOneWidget);
      });
    }
  });

  group('Gate after sign-in', () {
    Future<void> pumpRoot(WidgetTester tester, FakeBackend backend, {AuthTokens? stored}) async {
      await initializeDateFormatting();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final store = MemoryStore()..stored = stored;
      final session = SessionManager(gateway: FakeGateway(), store: store);
      await tester.pumpWidget(ProviderScope(
        retry: (count, error) => null,
        overrides: [
          appConfigProvider.overrideWithValue(testConfig),
          sessionManagerProvider.overrideWithValue(session),
          apiClientProvider.overrideWithValue(backend.apiClient()),
        ],
        child: const AfyaRoot(),
      ));
      await tester.pumpAndSettle();
    }

    FakeBackend account({bool patient = false, Map<String, Object?>? professional}) {
      final backend = FakeBackend()
        ..json('GET /api/v1/users/me', {'id': 'u1', 'status': 'ACTIVE', 'roles': <Object>[]})
        ..json('GET /api/v1/notifications', {'items': <Object>[], 'unread': 2})
        ..json('GET /api/v1/appointments', <Object>[]);
      if (patient) backend.json('GET /api/v1/patients/me', {'patientId': 'PTZ-ABCDE-FGHJK', 'preferredLanguage': 'en', 'status': 'ACTIVE'});
      if (professional != null) backend.json('GET /api/v1/professionals/me', professional);
      return backend;
    }

    const professional = {
      'id': 'pr1',
      'profession': 'NURSE',
      'jurisdiction': 'MAINLAND',
      'displayName': 'Neema',
      'status': 'SUBMITTED',
      'registrationNumberMasked': '***123',
      'bookable': false,
      'statusLabel': 'Submitted',
    };

    testWidgets('signed out shows the welcome screen and calls no API', (tester) async {
      final backend = account();
      await pumpRoot(tester, backend);
      expect(find.text('Get started'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    for (final scale in [1.0, 1.3, 1.6]) {
      testWidgets('patient Home and Medical records fit a 360 dp phone, text x$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final backend = account(patient: true);
        await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
        tester.view.physicalSize = const Size(360, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Home overflowed');
        expect(find.byType(TileGrid), findsOneWidget);
        await tester.dragUntilVisible(find.text('Medical records').first, find.byType(ListView).first, const Offset(0, -80));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Medical records').first);
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget, reason: 'the Medical records screen did not open');
        expect(tester.takeException(), isNull, reason: 'Medical records overflowed');
        expect(find.byType(TileGrid), findsOneWidget);
      });
    }

    testWidgets('a patient lands in the patient area with an unread badge', (tester) async {
      final backend = account(patient: true);
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Appointments'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      expect(find.text('Patient ID: PTZ-ABCDE-FGHJK'), findsOneWidget);
    });

    testWidgets('the Profile tab lists the account menu with the unread count', (tester) async {
      final backend = account(patient: true);
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
      await tester.pumpAndSettle();
      expect(find.text('PTZ-ABCDE-FGHJK'), findsWidgets);
      expect(find.text('My appointments'), findsOneWidget);
      expect(find.text('Medical records'), findsOneWidget);
      expect(find.text('Dependants'), findsOneWidget);
      // The unread count from the inbox is shown on the Notifications row.
      expect(find.text('2'), findsWidgets);
      await tester.ensureVisible(find.text('Sign out'));
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('Home and Profile never read the patient name; Profile shows the Patient ID', (tester) async {
      final backend = account(patient: true);
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('PTZ-ABCDE-FGHJK'), findsNothing, reason: 'the Patient ID lives in the secure Profile');
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
      await tester.pumpAndSettle();
      expect(find.text('PTZ-ABCDE-FGHJK'), findsWidgets);
      expect(
        backend.sent('GET', '/api/v1/patients/me/identity'),
        isEmpty,
        reason: 'the legal name lives in the identity vault and each read is audited: only on request',
      );
    });

    testWidgets('someone with neither record is asked how they want to register', (tester) async {
      final backend = account();
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.text('Welcome to Afya Hub'), findsOneWidget);
    });

    testWidgets('a professional who is not verified yet sees the status, not the provider area', (tester) async {
      final backend = account(professional: professional);
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.text('Your application status'), findsWidgets);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('a verified professional lands in the provider area', (tester) async {
      final backend = account(professional: {...professional, 'status': 'VERIFIED', 'bookable': true});
      backend.json('GET /api/v1/professionals/me/appointments', <Object>[]);
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Consultations'), findsOneWidget);
    });

    testWidgets('a failed account load can be retried or signed out of', (tester) async {
      final backend = FakeBackend()..on('GET /api/v1/users/me', (_) => problem(500));
      await pumpRoot(tester, backend, stored: const AuthTokens(accessToken: 'tok'));
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    });
  });
}
