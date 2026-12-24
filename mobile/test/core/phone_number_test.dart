import 'package:afya_hub/core/security/phone_number.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PhoneNumber? ok(String raw) => PhoneNumber.parse(raw).number;
  PhoneNumberProblem? problem(String? raw) => PhoneNumber.parse(raw).problem;

  group('accepted forms all give one canonical number', () {
    for (final raw in [
      '+255712345678',
      '255712345678',
      '0712345678',
      '712345678',
      '+255 712 345 678',
      '0712-345-678',
      ' 0712 345 678 ',
    ]) {
      test('"$raw"', () {
        expect(ok(raw)?.e164, '+255712345678');
        expect(ok(raw)?.display, '+255 712 345 678');
      });
    }
    test('a 6 prefix is a mobile too', () => expect(ok('0612345678')?.e164, '+255612345678'));
  });

  group('refused before any call', () {
    test('nothing', () {
      expect(problem(null), PhoneNumberProblem.empty);
      expect(problem(''), PhoneNumberProblem.empty);
      expect(problem('   '), PhoneNumberProblem.empty);
    });
    test('letters and symbols', () {
      expect(problem('07123abc78'), PhoneNumberProblem.notDigits);
      expect(problem('abc'), PhoneNumberProblem.notDigits);
      expect(problem('0712345678; DROP TABLE x'), PhoneNumberProblem.notDigits);
      expect(problem('+'), PhoneNumberProblem.notDigits);
      expect(problem('0712345678\n'), PhoneNumberProblem.notDigits);
    });
    test('digits that are not ASCII', () => expect(problem('٠٧١٢٣٤٥٦٧٨'), PhoneNumberProblem.notDigits));
    test('too short or too long', () {
      expect(problem('71234567'), PhoneNumberProblem.wrongLength);
      expect(problem('071234567'), PhoneNumberProblem.wrongLength);
      expect(problem('07123456789'), PhoneNumberProblem.wrongLength);
      expect(problem('+2557123456789'), PhoneNumberProblem.wrongLength);
      expect(problem('1'), PhoneNumberProblem.wrongLength);
      expect(problem('7' * 40), PhoneNumberProblem.wrongLength);
    });
    test('not a 6 or 7 after the country code', () {
      expect(problem('0812345678'), PhoneNumberProblem.wrongPrefix);
      expect(problem('+255512345678'), PhoneNumberProblem.wrongPrefix);
      expect(problem('0112345678'), PhoneNumberProblem.wrongPrefix);
    });
    test('another country code', () {
      expect(problem('+919876543210'), PhoneNumberProblem.wrongPrefix);
      expect(problem('+0712345678'), PhoneNumberProblem.wrongPrefix);
    });
  });

  test('a number never appears in a log line', () {
    final n = ok('0712345678')!;
    expect('$n', isNot(contains('712')));
  });
}
