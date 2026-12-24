import 'dart:async';
import 'dart:io';

import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/device_id_store.dart';
import 'package:afya_hub/core/storage/token_store.dart';
import 'package:afya_hub/features/common/authentication/presentation/otp_verification_screen.dart';
import 'package:afya_hub/features/common/authentication/presentation/sign_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';
import '../support/fake_session.dart';

class _FixedDeviceId implements DeviceIdStore {
  @override
  Future<String> read() async => 'device-0123456789abcdef';
}

const _route = 'POST /api/v1/auth/otp/challenges';

void main() {
  late FakeBackend backend;
  late FakeGateway gateway;
  late MemoryStore store;
  late SessionManager session;
  var clock = DateTime.utc(2026, 12, 23, 10);
  var issued = 0;

  setUp(() {
    clock = DateTime.utc(2026, 12, 23, 10);
    issued = 0;
    gateway = FakeGateway();
    store = MemoryStore();
    session = SessionManager(gateway: gateway, store: store, now: () => clock);
    backend = FakeBackend()
      ..on(_route, (_) {
        issued++;
        return jsonResponse({
          'challengeId': 'chal-0000-000$issued',
          'validForSeconds': 300,
          'resendAfterSeconds': 60,
        }, status: 201);
      });
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    await pumpScreen(
      tester,
      const SignInScreen(),
      backend,
      locale: locale,
      overrides: [
        sessionManagerProvider.overrideWithValue(session),
        deviceIdStoreProvider.overrideWithValue(_FixedDeviceId()),
        clockProvider.overrideWithValue(() => clock),
      ],
    );
  }

  final phoneField = find.byType(TextField);
  // The six code boxes only (the sign-in page stays in the tree under the code page).
  Finder codeBoxes() => find.descendant(of: find.byType(OtpVerificationScreen), matching: find.byType(TextField));

  Future<void> requestCodeFor(WidgetTester tester, String number, {String button = 'REQUEST OTP'}) async {
    await tester.enterText(phoneField, number);
    await tester.tap(find.text(button));
    await tester.pump();
    // Let the answer arrive and the page transition finish, so the sign-in page is no longer on screen.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    for (var i = 0; i < code.length; i++) {
      await tester.enterText(codeBoxes().at(i), code[i]);
      await tester.pump();
    }
  }

  Future<void> tick(WidgetTester tester, int seconds) async {
    clock = clock.add(Duration(seconds: seconds));
    await tester.pump(Duration(seconds: seconds));
  }

  FilledButton submit(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'SUBMIT'));

  Future<void> reachCodeScreen(WidgetTester tester) async {
    await pump(tester);
    await requestCodeFor(tester, '0712 345 678');
    expect(find.byType(OtpVerificationScreen), findsOneWidget);
  }

  group('mobile number step', () {
    testWidgets('shows the mock layout: toggle, +255 prefix, request button', (tester) async {
      await pump(tester);
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('Afya Hub ID'), findsOneWidget);
      expect(find.text('+255'), findsOneWidget);
      expect(find.text('REQUEST OTP'), findsOneWidget);
    });

    testWidgets('a bad number shows an inline message and sends nothing', (tester) async {
      await pump(tester);
      final cases = {
        '': 'Enter your mobile number.',
        '12345': 'A Tanzanian mobile number has 9 digits after +255.',
        '0712345': 'A Tanzanian mobile number has 9 digits after +255.',
        '07123456789': 'A Tanzanian mobile number has 9 digits after +255.',
        '0812345678': 'A Tanzanian mobile number starts with 6 or 7 after +255.',
        '+919876543210': 'A Tanzanian mobile number starts with 6 or 7 after +255.',
      };
      for (final entry in cases.entries) {
        await tester.enterText(phoneField, entry.key);
        await tester.tap(find.text('REQUEST OTP'));
        await tester.pump();
        expect(find.text(entry.value), findsOneWidget, reason: 'for "${entry.key}"');
      }
      expect(backend.requests, isEmpty);
    });

    testWidgets('letters and symbols cannot be typed at all, so a letters-only entry is "empty"', (tester) async {
      await pump(tester);
      await tester.enterText(phoneField, '07a1;2<script>3');
      expect(tester.widget<TextField>(phoneField).controller!.text, '07123');
      await tester.enterText(phoneField, 'abcdef');
      await tester.tap(find.text('REQUEST OTP'));
      await tester.pump();
      expect(find.text('Enter your mobile number.'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('the message goes away when the person types again', (tester) async {
      await pump(tester);
      await requestCodeFor(tester, '123');
      expect(find.text('A Tanzanian mobile number has 9 digits after +255.'), findsOneWidget);
      await tester.enterText(phoneField, '0712');
      await tester.pump();
      expect(find.text('A Tanzanian mobile number has 9 digits after +255.'), findsNothing);
    });

    testWidgets('a good number sends the canonical form and the device id, with no token, then opens the code screen', (tester) async {
      await pump(tester);
      await requestCodeFor(tester, '0712 345 678');
      final sent = backend.sent('POST', '/api/v1/auth/otp/challenges').single;
      expect(sent.body, '{"phoneNumber":"+255712345678","deviceId":"device-0123456789abcdef"}');
      expect(sent.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
      expect(sent.headers.keys.map((k) => k.toLowerCase()), isNot(contains('idempotency-key')));
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      expect(find.text('+255 712 345 678'), findsOneWidget);
      expect(find.text('Start by verifying your number'), findsOneWidget);
      expect(codeBoxes(), findsNWidgets(6));
    });

    testWidgets('while the request runs the button is busy and a second tap sends nothing more', (tester) async {
      final gate = Completer<String>();
      await pumpScreen(
        tester,
        const SignInScreen(),
        backend,
        overrides: [
          sessionManagerProvider.overrideWithValue(session),
          deviceIdStoreProvider.overrideWithValue(_HeldDeviceId(gate)),
          clockProvider.overrideWithValue(() => clock),
        ],
      );
      await tester.enterText(phoneField, '0712345678');
      await tester.tap(find.text('REQUEST OTP'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();
      gate.complete('device-0123456789abcdef');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.sent('POST', '/api/v1/auth/otp/challenges'), hasLength(1));
    });

    for (final c in <({String name, Object? answer, String message})>[
      (name: '400', answer: 400, message: 'Some details are not valid. Check them and try again.'),
      (name: '422', answer: 422, message: 'This request does not meet the rules. Check what you entered.'),
      (name: '503', answer: 503, message: 'Phone sign-in is not available right now. Try again later.'),
      (name: '500', answer: 500, message: 'Something went wrong on our side. Please try again later.'),
    ]) {
      testWidgets('a ${c.name} answer shows one calm message and keeps the number', (tester) async {
        backend.on(_route, (_) => problem(c.answer! as int));
        await pump(tester);
        await requestCodeFor(tester, '0712345678');
        expect(find.text(c.message), findsOneWidget);
        expect(find.textContaining('SECRET SERVER DETAIL'), findsNothing);
        expect(find.byType(OtpVerificationScreen), findsNothing);
        expect(tester.widget<TextField>(phoneField).controller!.text, '0712345678');
        // The button is usable again.
        expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
      });
    }

    testWidgets('429 says to try later with the wait, and never which limit', (tester) async {
      backend.on(_route, (_) => problem(429, headers: {'retry-after': '42'}));
      await pump(tester);
      await requestCodeFor(tester, '0712345678');
      expect(find.text('Too many attempts. Try again later, in about 42 seconds.'), findsOneWidget);
    });

    testWidgets('429 without a wait still says try later', (tester) async {
      backend.on(_route, (_) => problem(429));
      await pump(tester);
      await requestCodeFor(tester, '0712345678');
      expect(find.text('Too many attempts. Try again later.'), findsOneWidget);
    });

    testWidgets('offline shows the network message', (tester) async {
      backend = FakeBackend(checkContract: false)..on(_route, (_) => throw const SocketException('offline'));
      await pump(tester);
      await requestCodeFor(tester, '0712345678');
      expect(find.text('We cannot reach the service right now. Check your connection and try again.'), findsOneWidget);
    });

    testWidgets('a malformed success answer is refused, not trusted', (tester) async {
      backend.on(_route, (_) => jsonResponse({'challengeId': 'x', 'validForSeconds': 99999, 'resendAfterSeconds': -1}, status: 201));
      await pump(tester);
      await requestCodeFor(tester, '0712345678');
      expect(find.byType(OtpVerificationScreen), findsNothing);
      expect(find.text('We received an unexpected answer. Please try again later.'), findsOneWidget);
    });

    testWidgets('the Afya Hub ID tab keeps the browser sign-in for professionals', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Afya Hub ID'));
      await tester.pumpAndSettle();
      expect(find.text('REQUEST OTP'), findsNothing);
      expect(find.textContaining('Professionals and staff sign in on the secure page'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(session.status.value, SessionStatus.signedIn);
      expect(gateway.codes, isEmpty);
    });

    testWidgets('Swahili labels', (tester) async {
      await pump(tester, locale: const Locale('sw'));
      expect(find.text('Namba ya simu'), findsWidgets);
      expect(find.text('OMBA OTP'), findsOneWidget);
      await tester.tap(find.text('OMBA OTP'));
      await tester.pump();
      expect(find.text('Weka namba yako ya simu.'), findsOneWidget);
    });
  });

  group('code step', () {
    testWidgets('submit stays off until six digits are in, then signs in with the challenge id', (tester) async {
      await reachCodeScreen(tester);
      expect(submit(tester).onPressed, isNull);
      await typeCode(tester, '12345');
      expect(submit(tester).onPressed, isNull);
      await typeCode(tester, '123456');
      expect(submit(tester).onPressed, isNotNull);
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(gateway.codes.single.challengeId, 'chal-0000-0001');
      expect(gateway.codes.single.code, '123456');
      expect(session.status.value, SessionStatus.signedIn);
      expect(store.stored?.accessToken, 'c1');
      // Kept in memory for the registration form.
      expect(session.verifiedPhone?.e164, '+255712345678');
    });

    testWidgets('a pasted code fills every box', (tester) async {
      await reachCodeScreen(tester);
      await tester.enterText(codeBoxes().first, '654 321');
      await tester.pump();
      final digits = [for (final f in codeBoxes().evaluate()) (f.widget as TextField).controller!.text];
      expect(digits.join(), '654321');
      expect(submit(tester).onPressed, isNotNull);
    });

    testWidgets('only digits can be typed in a box', (tester) async {
      await reachCodeScreen(tester);
      await tester.enterText(codeBoxes().first, 'a');
      await tester.pump();
      expect((tester.widget<TextField>(codeBoxes().first)).controller!.text, '');
    });

    testWidgets('a wrong code gives one message, clears the boxes and counts the try', (tester) async {
      gateway.codeError = const ApiFailure(FailureKind.unauthorized, status: 401);
      await reachCodeScreen(tester);
      await typeCode(tester, '000000');
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('That code is not right, or it has expired. Check it and try again.'), findsOneWidget);
      expect([for (final f in codeBoxes().evaluate()) (f.widget as TextField).controller!.text].join(), '');
      expect(session.status.value, isNot(SessionStatus.signedIn));
      expect(store.stored, isNull);
    });

    testWidgets('after five wrong codes nothing more is sent until a new code is asked for', (tester) async {
      gateway.codeError = const ApiFailure(FailureKind.unauthorized, status: 401);
      await reachCodeScreen(tester);
      for (var i = 0; i < 5; i++) {
        await typeCode(tester, '111111');
        await tester.tap(find.text('SUBMIT'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gateway.codes, hasLength(5));
      expect(find.text('Too many wrong codes. Request a new code.'), findsOneWidget);
      await typeCode(tester, '222222');
      expect(submit(tester).onPressed, isNull);
      expect(gateway.codes, hasLength(5));
      // A new code unlocks it.
      await tick(tester, 61);
      await tester.tap(find.text('Resend OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      gateway.codeError = null;
      await typeCode(tester, '333333');
      expect(submit(tester).onPressed, isNotNull);
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(gateway.codes.last.challengeId, 'chal-0000-0002');
      expect(session.status.value, SessionStatus.signedIn);
    });

    testWidgets('offline while checking keeps the digits and says so', (tester) async {
      gateway.codeError = const ApiFailure(FailureKind.network);
      await reachCodeScreen(tester);
      await typeCode(tester, '123456');
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('We cannot reach the service right now. Check your connection and try again.'), findsOneWidget);
      expect([for (final f in codeBoxes().evaluate()) (f.widget as TextField).controller!.text].join(), '123456');
      // Offline does not count as a wrong code.
      gateway.codeError = null;
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(session.status.value, SessionStatus.signedIn);
    });

    testWidgets('rate limit and server failures while checking use calm messages', (tester) async {
      gateway.codeError = const ApiFailure(FailureKind.rateLimited, retryAfter: Duration(seconds: 30));
      await reachCodeScreen(tester);
      await typeCode(tester, '123456');
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Too many attempts. Try again later, in about 30 seconds.'), findsOneWidget);
      gateway.codeError = const ApiFailure(FailureKind.server, status: 500);
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Something went wrong on our side. Please try again later.'), findsOneWidget);
    });

    testWidgets('submit is off while the check runs, so a double tap sends once', (tester) async {
      final gate = Completer<AuthTokens>();
      final slow = _SlowGateway(gate);
      session = SessionManager(gateway: slow, store: store, now: () => clock);
      await reachCodeScreen(tester);
      await typeCode(tester, '123456');
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(OtpVerificationScreen), matching: find.byType(FilledButton)), warnIfMissed: false);
      await tester.pump();
      expect(slow.calls, 1);
      gate.complete(const AuthTokens(accessToken: 'c1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(session.status.value, SessionStatus.signedIn);
    });

    testWidgets('the code expires after validForSeconds and submit goes off', (tester) async {
      await reachCodeScreen(tester);
      expect(find.text('The code expires in 5:00'), findsOneWidget);
      await typeCode(tester, '123456');
      await tick(tester, 120);
      expect(find.text('The code expires in 3:00'), findsOneWidget);
      await tick(tester, 181);
      expect(find.text('This code has expired. Request a new one.'), findsOneWidget);
      expect(submit(tester).onPressed, isNull);
      expect(gateway.codes, isEmpty);
    });

    testWidgets('resend counts down from resendAfterSeconds, then sends a new code and restarts the clocks', (tester) async {
      await reachCodeScreen(tester);
      expect(find.text('Resend in 1:00'), findsOneWidget);
      // Disabled while counting.
      await tester.tap(find.text('Resend in 1:00'), warnIfMissed: false);
      await tester.pump();
      expect(backend.sent('POST', '/api/v1/auth/otp/challenges'), hasLength(1));
      await tick(tester, 30);
      expect(find.text('Resend in 0:30'), findsOneWidget);
      await tick(tester, 31);
      expect(find.text('Resend OTP'), findsOneWidget);
      await typeCode(tester, '123');
      await tester.tap(find.text('Resend OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(backend.sent('POST', '/api/v1/auth/otp/challenges'), hasLength(2));
      expect(find.text('A new code was sent'), findsOneWidget);
      expect(find.text('Resend in 1:00'), findsOneWidget);
      expect(find.text('The code expires in 5:00'), findsOneWidget);
      expect([for (final f in codeBoxes().evaluate()) (f.widget as TextField).controller!.text].join(), '');
      // The new challenge id is the one that is checked.
      await typeCode(tester, '123456');
      await tester.tap(find.text('SUBMIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(gateway.codes.single.challengeId, 'chal-0000-0002');
    });

    testWidgets('a resend that is rate limited shows the generic message and waits as told', (tester) async {
      await reachCodeScreen(tester);
      await tick(tester, 61);
      backend.on(_route, (_) => problem(429, headers: {'retry-after': '90'}));
      await tester.tap(find.text('Resend OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Too many attempts. Try again later, in about 90 seconds.'), findsOneWidget);
      expect(find.text('Resend in 1:30'), findsOneWidget);
    });

    testWidgets('the edit icon goes back to the number step with the number kept', (tester) async {
      await reachCodeScreen(tester);
      await tester.tap(find.byTooltip('Edit number'));
      await tester.pumpAndSettle();
      expect(find.byType(OtpVerificationScreen), findsNothing);
      expect(tester.widget<TextField>(phoneField).controller!.text, '0712 345 678');
    });

    testWidgets('Swahili code screen', (tester) async {
      await pump(tester, locale: const Locale('sw'));
      await requestCodeFor(tester, '0712345678', button: 'OMBA OTP');
      expect(find.text('Anza kwa kuthibitisha namba yako'), findsOneWidget);
      expect(find.text('THIBITISHA'), findsOneWidget);
      expect(find.text('Tuma tena baada ya 1:00'), findsOneWidget);
      expect(find.text('Msimbo utaisha baada ya 5:00'), findsOneWidget);
    });

    for (final scale in [1.0, 1.6]) {
      testWidgets('code screen fits 360x640 at text x$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await reachCodeScreen(tester);
        tester.view.physicalSize = const Size(360, 640);
        await tester.pump();
        await typeCode(tester, '123456');
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('SUBMIT'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('no print or log call in the sign-in code can leak a code, a number or a token', () {
    final files = [
      Directory('lib/features/common/authentication').listSync(recursive: true),
      Directory('lib/core/security').listSync(recursive: true),
    ].expand((e) => e).whereType<File>().where((f) => f.path.endsWith('.dart'));
    final bad = RegExp(r'\b(print|debugPrint|log|developer\.log)\s*\(');
    for (final f in files) {
      expect(bad.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}

class _HeldDeviceId implements DeviceIdStore {
  _HeldDeviceId(this._gate);

  final Completer<String> _gate;

  @override
  Future<String> read() => _gate.future;
}

class _SlowGateway extends FakeGateway {
  _SlowGateway(this._gate);

  final Completer<AuthTokens> _gate;
  int calls = 0;

  @override
  Future<AuthTokens> signInWithCode({required String challengeId, required String code}) {
    calls++;
    return _gate.future;
  }
}
