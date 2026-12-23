import 'package:afya_hub/shared/services/validators.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/api_contract.dart';

void main() {
  group('API contract check (the guard behind every FakeBackend test)', () {
    final contract = ApiContract.instance;

    test('reads the operations of the OpenAPI file', () {
      expect(contract.operationCount, greaterThan(80));
    });

    test('accepts documented operations, with path parameters', () {
      expect(contract.check('GET', '/api/v1/patients/me', {}), isEmpty);
      expect(contract.check('GET', '/api/v1/appointments/3f2c1b3a-0000-4000-8000-000000000001', {}), isEmpty);
      expect(contract.check('POST', '/api/v1/payments/intents', {'Idempotency-Key': 'abcdefgh-1234'}), isEmpty);
    });

    test('rejects an undocumented path, an undocumented method and a path that only starts like a real one', () {
      expect(contract.check('GET', '/api/v1/not-a-thing', {}), isNotEmpty);
      expect(contract.check('DELETE', '/api/v1/patients/me', {}), isNotEmpty);
      expect(contract.check('GET', '/api/v1/patients/me/extra/segments', {}), isNotEmpty);
    });

    test('rejects a missing or malformed Idempotency-Key where it is required or sent', () {
      expect(contract.check('POST', '/api/v1/payments/intents', {}), isNotEmpty);
      expect(contract.check('POST', '/api/v1/payments/intents', {'Idempotency-Key': 'short'}), isNotEmpty);
      expect(contract.check('POST', '/api/v1/payments/intents', {'idempotency-key': 'has spaces in it!'}), isNotEmpty);
    });
  });

  group('Phone number check (client side; the server checks again)', () {
    test('accepts +, a non-zero first digit and 8 to 15 digits, ignoring spaces and hyphens', () {
      for (final ok in ['+255712345678', '+255 712 345 678', '+255-712-345-678', '+12345678', '+123456789012345']) {
        expect(Validators.phone(ok), isTrue, reason: ok);
      }
    });

    test('refuses anything shorter, longer, without + or with letters', () {
      for (final bad in [
        '',
        '1',
        '12',
        '123',
        '+',
        '+1',
        '+12',
        '+123',
        '+1234567',
        '+1234567890123456',
        '0712345678',
        '255712345678',
        '+0712345678',
        '+255abc712345',
        '++255712345678',
        ' ',
        '+255 712 345 67x',
      ]) {
        expect(Validators.phone(bad), isFalse, reason: bad);
      }
    });
  });
}
