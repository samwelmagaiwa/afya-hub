import 'package:afya_hub/core/constants/east_africa_time.dart';
import 'package:afya_hub/core/constants/idempotency.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:afya_hub/shared/models/appointment_models.dart';
import 'package:afya_hub/shared/models/clinical_models.dart';
import 'package:afya_hub/shared/services/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Idempotency keys', () {
    final pattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

    test('match the contract and differ each time', () {
      final keys = {for (var i = 0; i < 50; i++) newIdempotencyKey()};
      expect(keys, hasLength(50));
      expect(keys.every(pattern.hasMatch), isTrue);
    });

    test('the same request keeps its key and another request gets a new one', () {
      final keys = IdempotencyKeys();
      final first = keys.forRequest('slot-1');
      expect(keys.forRequest('slot-1'), first);
      expect(keys.forRequest('slot-2'), isNot(first));
    });

    test('a finished request starts a new key', () {
      final keys = IdempotencyKeys();
      final first = keys.forRequest('slot-1');
      keys.reset();
      expect(keys.forRequest('slot-1'), isNot(first));
    });
  });

  group('East Africa Time', () {
    test('00:30 EAT on the 10th is the 9th in UTC but still the 10th here', () {
      final instant = DateTime.utc(2026, 12, 9, 21, 30);
      expect(toEat(instant).day, 10);
      expect(startOfEatDay(instant), DateTime.utc(2026, 12, 9, 21));
    });

    test('query times carry the +03:00 offset whatever the phone zone is', () {
      expect(isoWithEat(DateTime.utc(2026, 12, 9, 21, 30, 5)), '2026-12-10T00:30:05+03:00');
    });
  });

  group('Validators (a convenience; the server decides)', () {
    test('names', () {
      expect(Validators.legalName('Amina Mushi'), isTrue);
      expect(Validators.legalName("Neema O'Connor-Mwita"), isTrue);
      expect(Validators.legalName('A'), isFalse);
      expect(Validators.legalName('<script>'), isFalse);
      expect(Validators.legalName('x' * 121), isFalse);
    });

    test('phones use the international format', () {
      expect(Validators.phone('+255 712 345 678'), isTrue);
      expect(Validators.phone('0712345678'), isFalse);
      expect(Validators.phone('+0123456789'), isFalse);
    });

    test('a patient phone takes the sign-in forms and gives +255', () {
      for (final ok in ['0712000111', '712000111', '255712000111', '+255712000111', ' 0712 000-111 ']) {
        expect(Validators.patientPhone(ok), '+255712000111', reason: ok);
      }
      expect(Validators.patientPhone('0612000111'), '+255612000111');
    });

    test('a patient phone keeps other international numbers', () {
      expect(Validators.patientPhone('+44 20 7946-0958'), '+442079460958');
      expect(Validators.patientPhone('+919876543210'), '+919876543210');
      // A Tanzanian landline is not a sign-in number but has always been accepted here.
      expect(Validators.patientPhone('+255 22 215 0302'), '+255222150302');
    });

    test('a patient phone that cannot be right is refused', () {
      for (final bad in [
        '',
        '+',
        'abc',
        '12345',
        '0812000111', // not a mobile prefix
        '07120001', // short
        '07120001112', // long
        '919876543210', // another country without +
        '+0712000111',
        '+25571200011', // mobile, one digit short
        '+2557120001112', // mobile, one digit long
        '+2550712000111', // country code and the leading 0
        '+255 712 000 11x',
        '0712000111; DROP TABLE x',
      ]) {
        expect(Validators.patientPhone(bad), isNull, reason: bad);
      }
    });

    test('registration numbers', () {
      expect(Validators.registrationNumber('MCT/12345'), isTrue);
      expect(Validators.registrationNumber('ab'), isFalse);
      expect(Validators.registrationNumber('12 34'), isFalse);
    });

    test('birth dates must be in the past, and a child under 18', () {
      final now = DateTime(2026, 12, 14, 15);
      expect(Validators.birthDate(DateTime(1990, 5, 1), now: now), isTrue);
      expect(Validators.birthDate(DateTime(2026, 12, 14), now: now), isFalse);
      expect(Validators.birthDate(DateTime(2027, 1, 1), now: now), isFalse);
      expect(Validators.birthDate(DateTime(2015, 1, 1), youngerThanYears: 18, now: now), isTrue);
      expect(Validators.birthDate(DateTime(2000, 1, 1), youngerThanYears: 18, now: now), isFalse);
    });

    test('positions must be inside Tanzania', () {
      expect(Validators.inTanzania(-6.79, 39.21), isTrue);
      expect(Validators.inTanzania(51.5, -0.1), isFalse);
    });
  });

  group('Models read the contract strictly', () {
    test('an unknown enum value falls back instead of crashing', () {
      expect(AppointmentStatus.parse('SOMETHING_NEW'), AppointmentStatus.unknown);
      expect(AppointmentStatus.parse('CONFIRMED'), AppointmentStatus.confirmed);
    });

    test('an appointment keeps the instants in UTC', () {
      final a = Appointment.fromJson({
        'id': 'a',
        'status': 'CONFIRMED',
        'startsAt': '2026-12-10T09:00:00+03:00',
        'endsAt': '2026-12-10T09:30:00+03:00',
        'family': 'CONSULTATION',
        'mode': 'FACILITY',
        'providerId': 'p',
        'providerName': 'Dr A',
        'facilityId': 'f',
        'facilityName': 'F',
        'subject': {'publicId': 'PTZ-ABCDE-FGHJK'},
      });
      expect(a.startsAt, DateTime.utc(2026, 12, 10, 6));
      expect(a.status.isOpen, isTrue);
    });

    test('a missing required field is a FormatException', () {
      expect(() => Appointment.fromJson({'id': 'a'}), throwsFormatException);
    });

    test('a procedure knows when the patient supplies items', () {
      final p = NursingProcedure.fromJson({
        'code': 'WOUND_DRESSING',
        'version': 1,
        'name': 'Wound dressing',
        'summary': 's',
        'expectedMinutes': 20,
        'requiresPrescription': false,
        'requiresReferral': true,
        'items': [
          {'name': 'Dressing', 'kind': 'CONSUMABLE', 'responsible': 'PATIENT'},
        ],
      });
      expect(p.hasPatientItems, isTrue);
      expect(p.needsPrescriptionOrReferral, isTrue);
    });
  });
}
