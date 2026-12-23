import 'dart:convert';

import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/features/provider/earnings/data/payout_repository.dart';
import 'package:afya_hub/features/provider/earnings/presentation/earnings_screen.dart';
import 'package:afya_hub/features/provider/earnings/presentation/payout_input.dart';
import 'package:afya_hub/features/provider/earnings/presentation/request_payout_screen.dart';
import 'package:afya_hub/features/provider/earnings/presentation/set_payout_number_screen.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/payout_models.dart';
import 'package:afya_hub/shared/services/labels.dart';
import 'package:afya_hub/shared/services/validators.dart';
import 'package:afya_hub/shared/design_system/afya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

final keyPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

Map<String, Object?> balanceJson({
  int available = 185000,
  bool destinationReady = true,
  bool payoutOpen = false,
  int shortfall = 0,
}) => {
  'availableAmount': available,
  'inHoldAmount': 60000,
  'notCompletedAmount': 25000,
  'disputedAmount': 0,
  'committedAmount': 0,
  'shortfallAmount': shortfall,
  'minimumAmount': 10000,
  'maximumAmount': 5000000,
  'holdDays': 7,
  'destinationReady': destinationReady,
  'payoutOpen': payoutOpen,
  'currency': 'TZS',
};

Map<String, Object?> accountJson({String? active = '255*****678', String? pending, DateTime? pendingAt}) => {
  'activeNumber': active,
  'activeSince': active == null ? null : DateTime.now().toUtc().subtract(const Duration(days: 30)).toIso8601String(),
  'pendingNumber': pending,
  'pendingEffectiveAt': pendingAt?.toUtc().toIso8601String(),
};

Map<String, Object?> payoutJson({String id = 'po1', String status = 'REQUESTED', int amount = 50000}) => {
  'id': id,
  'amount': amount,
  'currency': 'TZS',
  'status': status,
  'destination': '255*****678',
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'settledAt': status == 'SUCCEEDED' ? DateTime.now().toUtc().toIso8601String() : null,
};

FakeBackend backendWith({
  Map<String, Object?>? balance,
  Map<String, Object?>? account,
  List<Map<String, Object?>> payouts = const [],
}) => FakeBackend()
  ..json('GET /api/v1/payouts/balance', balance ?? balanceJson())
  ..json('GET /api/v1/payouts/account', account ?? accountJson())
  ..json('GET /api/v1/payouts', {'items': payouts});

void main() {
  group('Payout endpoints', () {
    test('balance, account and history are read as the server sent them', () async {
      final backend = backendWith(
        payouts: [payoutJson(), payoutJson(id: 'po2', status: 'SUCCEEDED', amount: 70000)],
      );
      final repo = PayoutRepository(backend.apiClient());
      final b = await repo.balance();
      expect(b.availableAmount, 185000);
      expect(b.canAsk, isTrue);
      expect((await repo.account()).activeNumber, '255*****678');
      final list = await repo.mine();
      expect(list.map((p) => p.status), [PayoutStatus.requested, PayoutStatus.succeeded]);
      final r = backend.sent('GET', '/api/v1/payouts').where((r) => r.url.path == '/api/v1/payouts').single;
      expect(r.url.queryParameters, {'limit': '20', 'offset': '0'});
    });

    test('PUT /payouts/account sends only the number the person typed', () async {
      final backend = FakeBackend()
        ..json('PUT /api/v1/payouts/account', accountJson(pending: '255*****111', pendingAt: DateTime.now().add(const Duration(hours: 48))));
      final account = await PayoutRepository(backend.apiClient()).setNumber('0712 345 111');
      final r = backend.sent('PUT', '/api/v1/payouts/account').single;
      expect(jsonDecode(r.body), {'phoneNumber': '0712 345 111'});
      expect(account.pendingNumber, '255*****111');
      expect(account.pendingEffectiveAt, isNotNull);
      expect(jsonEncode(account.pendingNumber), isNot(contains('0712')));
    });

    test('POST /payouts sends the key and only the amount; DELETE and cancel use the documented paths', () async {
      final backend = FakeBackend()
        ..json('POST /api/v1/payouts', payoutJson(), status: 201)
        ..json('DELETE /api/v1/payouts/account/pending', accountJson())
        ..json('POST /api/v1/payouts/po1/cancel', payoutJson(status: 'CANCELLED'));
      final repo = PayoutRepository(backend.apiClient());
      await repo.request(amount: 50000, idempotencyKey: 'key-key-key-1');
      final r = backend.sent('POST', '/api/v1/payouts').where((r) => r.url.path == '/api/v1/payouts').single;
      expect(r.headers['Idempotency-Key'], 'key-key-key-1');
      expect(jsonDecode(r.body), {'amount': 50000}, reason: 'no professional, destination or status may be sent');
      await repo.cancelPendingNumber();
      expect((await repo.cancel('po1')).status, PayoutStatus.cancelled);
    });

    for (final entry in {
      400: FailureKind.invalid,
      403: FailureKind.forbidden,
      404: FailureKind.notFound,
      422: FailureKind.ruleViolation,
      429: FailureKind.rateLimited,
      500: FailureKind.server,
    }.entries) {
      test('${entry.key} on asking for a payout becomes ${entry.value.name}, without the server text', () async {
        final backend = FakeBackend()..on('POST /api/v1/payouts', (_) => problem(entry.key));
        await expectLater(
          PayoutRepository(backend.apiClient()).request(amount: 50000, idempotencyKey: 'key-key-key-1'),
          throwsA(
            isA<ApiFailure>()
                .having((f) => f.kind, 'kind', entry.value)
                .having((f) => f.toString(), 'text', isNot(contains('SECRET'))),
          ),
        );
      });
    }
  });

  group('Payout statuses', () {
    test('an unknown status is in progress, can be neither paid nor withdrawn', () {
      final p = Payout.fromJson(payoutJson(status: 'SOMETHING_NEW'));
      expect(p.status, PayoutStatus.unknown);
      expect(p.status.isOpen, isTrue);
      expect(p.status.canCancel, isFalse);
      expect(p.status.tone, isNot(Tone.success));
    });

    test('only a confirmed payout is green and only two states can be withdrawn', () {
      for (final s in PayoutStatus.values) {
        expect(s.tone == Tone.success, s == PayoutStatus.succeeded, reason: s.name);
        expect(s.canCancel, s == PayoutStatus.requested || s == PayoutStatus.reviewed, reason: s.name);
      }
    });

    test('the form is offered only with a number, nothing open and enough available', () {
      expect(PayoutBalance.fromJson(balanceJson()).canAsk, isTrue);
      expect(PayoutBalance.fromJson(balanceJson(destinationReady: false)).canAsk, isFalse);
      expect(PayoutBalance.fromJson(balanceJson(payoutOpen: true)).canAsk, isFalse);
      expect(PayoutBalance.fromJson(balanceJson(available: 9999)).canAsk, isFalse);
    });
  });

  group('Input checks', () {
    test('Tanzanian mobile numbers', () {
      for (final ok in ['0712345678', '0712 345 678', '+255712345678', '255 712-345-678', '0612345678']) {
        expect(Validators.tzMobileNumber(ok), isTrue, reason: ok);
      }
      for (final bad in ['', '1', '0712', '071234567', '07123456789', '0812345678', '+254712345678', '++255712345678', 'abc', '07123456a8', '+1 202 555 0100']) {
        expect(Validators.tzMobileNumber(bad), isFalse, reason: bad);
      }
    });

    test('amounts are whole shillings only', () {
      expect(parsePayoutAmount('50000'), 50000);
      expect(parsePayoutAmount(' 50,000 '), 50000);
      expect(parsePayoutAmount('1 000 000'), 1000000);
      for (final bad in ['', ' ', '0.5', '50000.00', '-5', '+5', 'abc', '5e5', '1234567890', '१२३']) {
        expect(parsePayoutAmount(bad), isNull, reason: bad);
      }
    });
  });

  group('Earnings screen', () {
    testWidgets('shows the figures as sent and only masked numbers', (tester) async {
      final backend = backendWith(payouts: [payoutJson(), payoutJson(id: 'po2', status: 'SUCCEEDED', amount: 70000)]);
      await pumpScreen(tester, const EarningsScreen(), backend);
      await tester.pumpAndSettle();
      expect(find.text('TSh 185,000'), findsOneWidget);
      expect(find.textContaining('255*****678'), findsWidgets);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Waiting for review'), findsOneWidget);
      // Only a request that is still waiting can be withdrawn.
      expect(find.text('Withdraw request'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a waiting number change is shown and can be cancelled', (tester) async {
      final backend = backendWith(account: accountJson(pending: '255*****999', pendingAt: DateTime.now().add(const Duration(hours: 40))))
        ..json('DELETE /api/v1/payouts/account/pending', accountJson());
      await pumpScreen(tester, const EarningsScreen(), backend);
      await tester.pumpAndSettle();
      expect(find.textContaining('255*****999'), findsOneWidget);
      await tester.tap(find.text('Cancel this change'));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '/api/v1/payouts/account/pending'), hasLength(1));
    });

    testWidgets('withdrawing a request calls the documented route', (tester) async {
      final backend = backendWith(payouts: [payoutJson()])..json('POST /api/v1/payouts/po1/cancel', payoutJson(status: 'CANCELLED'));
      await pumpScreen(tester, const EarningsScreen(), backend);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Withdraw request'));
      await tester.pumpAndSettle();
      expect(backend.sent('POST', '/api/v1/payouts/po1/cancel'), hasLength(1));
    });

    testWidgets('no ask button while a payout is open, with no number, or with too little', (tester) async {
      for (final entry in {
        'A payout request is already open': balanceJson(payoutOpen: true),
        'Set a payout number first': balanceJson(destinationReady: false),
        'at least TSh 10,000 is available': balanceJson(available: 5000),
      }.entries) {
        await pumpScreen(tester, const EarningsScreen(), backendWith(balance: entry.value, account: accountJson(active: entry.value['destinationReady'] == false ? null : '255*****678')));
        await tester.pumpAndSettle();
        expect(find.textContaining(entry.key), findsOneWidget, reason: entry.key);
        expect(find.widgetWithText(FilledButton, 'Ask for a payout'), findsNothing, reason: entry.key);
      }
    });

    testWidgets('a shortfall after a refund is explained', (tester) async {
      await pumpScreen(tester, const EarningsScreen(), backendWith(balance: balanceJson(available: 0, shortfall: 12000)));
      await tester.pumpAndSettle();
      expect(find.textContaining('TSh 12,000'), findsOneWidget);
    });

    testWidgets('a refused balance read shows a translated sentence, never server text', (tester) async {
      final backend = FakeBackend()
        ..on('GET /api/v1/payouts/balance', (_) => problem(403))
        ..json('GET /api/v1/payouts/account', accountJson())
        ..json('GET /api/v1/payouts', {'items': <Object>[]});
      await pumpScreen(tester, const EarningsScreen(), backend);
      await tester.pumpAndSettle();
      expect(find.textContaining('SECRET'), findsNothing);
      expect(find.text('Try again'), findsWidgets);
    });

    for (final scale in [1.0, 1.6]) {
      testWidgets('fits a 360 dp phone at text x$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpScreen(tester, const EarningsScreen(), backendWith(payouts: [payoutJson()]));
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Asking for a payout', () {
    PayoutBalance balance() => PayoutBalance.fromJson(balanceJson());
    Future<void> pump(WidgetTester tester, FakeBackend backend) => pumpScreen(
      tester,
      RequestPayoutScreen(balance: balance(), destination: '255*****678'),
      backend,
    );

    testWidgets('hostile amounts are refused on the phone and nothing is sent', (tester) async {
      final backend = FakeBackend();
      await pump(tester, backend);
      for (final text in ['', '0', '500', '9999', '5000001', '200000', '1.5', '-5']) {
        await tester.enterText(find.byType(TextField), text);
        await tester.tap(find.widgetWithText(FilledButton, 'Ask for a payout'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing, reason: 'amount "$text"');
      }
      expect(backend.requests, isEmpty);
    });

    testWidgets('nothing is sent before the person confirms, and the confirmation names amount and masked number', (tester) async {
      final backend = FakeBackend()..json('POST /api/v1/payouts', payoutJson(), status: 201);
      await pump(tester, backend);
      await tester.enterText(find.byType(TextField), '50000');
      await tester.tap(find.widgetWithText(FilledButton, 'Ask for a payout'));
      await tester.pumpAndSettle();
      expect(find.textContaining('TSh 50,000'), findsWidgets);
      expect(find.textContaining('255*****678'), findsWidgets);
      expect(find.textContaining('Two members of staff'), findsOneWidget);
      expect(backend.requests, isEmpty);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(backend.requests, isEmpty);
    });

    testWidgets('confirming sends one request with the key and only the amount', (tester) async {
      final backend = FakeBackend()
        ..json('POST /api/v1/payouts', payoutJson(), status: 201)
        ..json('GET /api/v1/payouts/balance', balanceJson())
        ..json('GET /api/v1/payouts/account', accountJson())
        ..json('GET /api/v1/payouts', {'items': <Object>[]});
      await pump(tester, backend);
      await tester.enterText(find.byType(TextField), '50,000');
      await tester.tap(find.widgetWithText(FilledButton, 'Ask for a payout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      final sent = backend.sent('POST', '/api/v1/payouts').where((r) => r.url.path == '/api/v1/payouts').toList();
      expect(sent, hasLength(1));
      expect(jsonDecode(sent.single.body), {'amount': 50000});
      expect(sent.single.headers['Idempotency-Key'], matches(keyPattern));
    });

    testWidgets('a retry of the same amount reuses the key; another amount gets a new one', (tester) async {
      var fail = true;
      final backend = FakeBackend()
        ..on('POST /api/v1/payouts', (_) => fail ? problem(500) : jsonResponse(payoutJson(), status: 201))
        ..json('GET /api/v1/payouts/balance', balanceJson())
        ..json('GET /api/v1/payouts/account', accountJson())
        ..json('GET /api/v1/payouts', {'items': <Object>[]});
      await pump(tester, backend);
      Future<void> ask(String amount) async {
        await tester.enterText(find.byType(TextField), amount);
        await tester.tap(find.widgetWithText(FilledButton, 'Ask for a payout'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
      }

      await ask('50000');
      expect(find.textContaining('SECRET'), findsNothing);
      await ask('50000');
      await ask('60000');
      fail = false;
      final keys = backend.sent('POST', '/api/v1/payouts').where((r) => r.url.path == '/api/v1/payouts').map((r) => r.headers['Idempotency-Key']).toList();
      expect(keys, hasLength(3));
      expect(keys[0], keys[1], reason: 'same amount, same key');
      expect(keys[2], isNot(keys[0]), reason: 'another amount, another key');
    });

    testWidgets('a refused request (422) says so in a translated sentence', (tester) async {
      final backend = FakeBackend()..on('POST /api/v1/payouts', (_) => problem(422));
      await pump(tester, backend);
      await tester.enterText(find.byType(TextField), '50000');
      await tester.tap(find.widgetWithText(FilledButton, 'Ask for a payout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(find.textContaining('cannot be done now'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });
  });

  group('Setting the payout number', () {
    testWidgets('bad numbers are refused on the phone and nothing is sent', (tester) async {
      final backend = FakeBackend();
      await pumpScreen(tester, const SetPayoutNumberScreen(), backend);
      for (final text in ['', '1', '0712', '0812345678', '+254712345678', '07123456789']) {
        await tester.enterText(find.byType(TextField), text);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing, reason: '"$text"');
        expect(find.textContaining('Enter a Tanzanian mobile number'), findsOneWidget, reason: '"$text"');
      }
      expect(backend.requests, isEmpty);
    });

    testWidgets('letters cannot be typed into the field', (tester) async {
      await pumpScreen(tester, const SetPayoutNumberScreen(), FakeBackend());
      await tester.enterText(find.byType(TextField), '07ab12 3x4-5');
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '0712 34-5');
    });

    testWidgets('the number is shown back for checking, nothing is sent until confirmed', (tester) async {
      final backend = FakeBackend()..json('PUT /api/v1/payouts/account', accountJson(pending: '255*****678', pendingAt: DateTime.now().add(const Duration(hours: 48))));
      await pumpScreen(tester, const SetPayoutNumberScreen(), backend);
      await tester.enterText(find.byType(TextField), '0712 345 678');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0712 345 678'), findsWidgets);
      expect(backend.requests, isEmpty);
      await tester.tap(find.text('Yes, save it'));
      await tester.pumpAndSettle();
      final r = backend.sent('PUT', '/api/v1/payouts/account').single;
      expect(jsonDecode(r.body), {'phoneNumber': '0712 345 678'});
    });

    testWidgets('a refused number (422) gives one calm sentence and never says who else has it', (tester) async {
      final backend = FakeBackend()..on('PUT /api/v1/payouts/account', (_) => problem(422));
      await pumpScreen(tester, const SetPayoutNumberScreen(), backend);
      await tester.enterText(find.byType(TextField), '0712345678');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, save it'));
      await tester.pumpAndSettle();
      expect(find.textContaining('This number cannot be used'), findsOneWidget);
      expect(find.textContaining('SECRET'), findsNothing);
    });
  });

  test('status wire values parse and an unknown or missing one falls back', () {
    for (final s in PayoutStatus.values) {
      expect(s.wire, isNotEmpty);
    }
    expect(PayoutStatus.parse('REQUESTED'), PayoutStatus.requested);
    expect(PayoutStatus.parse(null), PayoutStatus.unknown);
    expect(PayoutStatusLabel(PayoutStatus.succeeded).tone, Tone.success);
  });
}
