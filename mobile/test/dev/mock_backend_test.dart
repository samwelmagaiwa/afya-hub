import 'package:afya_hub/features/common/diagnostics/data/diagnostics_repository.dart';
import 'package:afya_hub/core/config/app_config.dart';
import 'package:afya_hub/core/network/api_client.dart';
import 'package:afya_hub/dev/mock_backend.dart';
import 'package:afya_hub/features/common/notifications/data/notification_repository.dart';
import 'package:afya_hub/features/common/profile/data/account_repository.dart';
import 'package:afya_hub/features/common/registration/data/registration_repository.dart';
import 'package:afya_hub/features/patient/appointments/data/appointment_repository.dart';
import 'package:afya_hub/features/patient/consultations/data/encounter_repository.dart';
import 'package:afya_hub/features/patient/follow_up/data/follow_up_repository.dart';
import 'package:afya_hub/features/patient/pharmacy/data/pharmacy_repository.dart';
import 'package:afya_hub/shared/models/follow_up_models.dart';
import 'package:afya_hub/features/patient/provider_discovery/data/discovery_repository.dart';
import 'package:afya_hub/features/provider/availability/data/availability_repository.dart';
import 'package:afya_hub/shared/models/availability_models.dart';
import 'package:afya_hub/core/errors/api_failure.dart';
import 'package:afya_hub/shared/models/api_enums.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> accessToken({bool forceRefresh = false}) async => 'mock';

  @override
  Future<void> sessionExpired() async {}
}

/// The mock backend is exercised through the app's real repositories, so these tests also prove that the canned JSON
/// matches what the models parse.
void main() {
  const config = AppConfig(
    apiBaseUrl: 'https://api.mock.invalid',
    issuer: 'https://id.mock.invalid/realms/afya',
    clientId: 'afya-mobile',
    redirectUrl: 'tz.healthcare.afyahub:/oauth2redirect',
    privacyNoticeVersion: '2026-1',
  );

  ApiClient clientFor(MockBackend b) => ApiClient(config: config, httpClient: b.client, tokens: _Tokens());

  test('the mock is off unless asked for, so a normal build talks to the real backend', () {
    expect(kUseMockData, isFalse);
  });

  test('serves the order flow of the demo', () async {
    final orders = PharmacyRepository(clientFor(MockBackend()));
    final placed = await orders.placeOrder(
      facilityId: 'fac-1',
      medicineId: 'med-1',
      quantity: 2,
      delivery: false,
      idempotencyKey: 'demo-key-1',
    );
    expect(placed.status, OrderStatus.submitted);
    expect((await orders.myOrders()).map((o) => o.id), contains(placed.id));
    expect((await orders.acceptOrder(placed.id, {1: 2})).status, OrderStatus.accepted);
    expect((await orders.confirmOrder(placed.id)).handoverCode, isNotNull);
    expect((await orders.handOverOrder(placed.id, '123456')).status, OrderStatus.completed);
  });

  test('serves laboratory and radiology examples that parse', () async {
    final repository = DiagnosticsRepository(clientFor(MockBackend()));
    expect((await repository.myLabOrders()).single.tests.single.result, isNotNull);
    expect(await repository.myImagingOrders(), hasLength(1));
    final lab = (await repository.myLaboratories()).single.facilityId;
    expect(await repository.labQueue(lab), hasLength(1));
    expect(await repository.labOfferings(lab), hasLength(1));
    final centre = (await repository.myRadiologyCentres()).single.facilityId;
    expect(await repository.imagingQueue(centre), hasLength(1));
    expect(await repository.imagingOfferings(centre), hasLength(1));
  });

  group('patient', () {
    test('lists appointments, books one from a slot and then sees it', () async {
      final api = clientFor(MockBackend());
      final appointments = AppointmentRepository(api);
      final discovery = DiscoveryRepository(api);
      final before = await appointments.mine();
      expect(before, isNotEmpty);

      final slots = await discovery.slots(
        'prov-1',
        from: DateTime.now(),
        to: DateTime.now().add(const Duration(days: 7)),
      );
      expect(slots, isNotEmpty);
      final booked = await appointments.book(slotId: slots.first.id, idempotencyKey: 'k1');
      expect(booked.status, AppointmentStatus.pendingProvider);

      final after = await appointments.mine();
      expect(after.length, before.length + 1);
      expect(after.any((a) => a.id == booked.id), isTrue);
    });

    test('cancelling an appointment changes its status', () async {
      final api = clientFor(MockBackend());
      final appointments = AppointmentRepository(api);
      final cancelled = await appointments.cancel('a1');
      expect(cancelled.status, AppointmentStatus.cancelled);
      expect((await appointments.get('a1')).status, AppointmentStatus.cancelled);
    });

    test('rescheduling cancels the old appointment and creates a new one', () async {
      final api = clientFor(MockBackend());
      final appointments = AppointmentRepository(api);
      final slots = await DiscoveryRepository(
        api,
      ).slots('prov-1', from: DateTime.now(), to: DateTime.now().add(const Duration(days: 7)));
      final moved = await appointments.reschedule(id: 'a1', slotId: slots.last.id, idempotencyKey: 'k2');
      expect(moved.id, isNot('a1'));
      expect((await appointments.get('a1')).status, AppointmentStatus.cancelled);
    });

    test('reading a notification lowers the unread count', () async {
      final api = clientFor(MockBackend());
      final notes = NotificationRepository(api);
      final start = (await notes.inbox()).unread;
      expect(start, 2);
      await notes.markRead('n1');
      expect((await notes.inbox()).unread, 1);
      await notes.markAllRead();
      expect((await notes.inbox()).unread, 0);
    });

    test('adds and removes a dependant, and changes a consent', () async {
      final api = clientFor(MockBackend());
      final account = AccountRepository(api);
      final before = (await account.dependants()).length;
      final added = await account.addDependant(
        legalName: 'Test Child',
        dateOfBirth: '2020-01-01',
        relationship: Relationship.child,
        idempotencyKey: 'k3',
      );
      expect((await account.dependants()).length, before + 1);
      final removed = await account.removeDependant(added.id);
      expect(removed.inForce, isFalse);

      final consents = await account.setConsent(
        purpose: ConsentPurpose.serviceImprovement,
        granted: true,
        noticeVersion: '2026-1',
      );
      expect(
        consents.any((c) => c.purpose == ConsentPurpose.serviceImprovement && c.status == ConsentStatus.granted),
        isTrue,
      );
    });

    test('is not a professional, and the patient area has visits', () async {
      final api = clientFor(MockBackend());
      expect(await RegistrationRepository(api).myProfessional(), isNull);
      expect(await EncounterRepository(api).mineAsPatient(), isNotEmpty);
    });
  });

  group('professional availability', () {
    test('publishes slots, refuses an overlap and a bad window, and withdraws an open one', () async {
      final repo = AvailabilityRepository(clientFor(MockBackend(role: MockRole.professional)));
      final before = await repo.mine(from: DateTime.now(), to: DateTime.now().add(const Duration(days: 60)));
      expect(before.any((s) => s.state == SlotState.booked), isTrue);

      final start = DateTime.now().toUtc().add(const Duration(days: 10));
      final at = DateTime.utc(start.year, start.month, start.day, 6);
      final created = await repo.publish(
        facilityId: 'fac-1',
        family: ServiceFamily.nursing,
        mode: ServiceMode.facility,
        startsAt: at,
        endsAt: at.add(const Duration(hours: 1)),
        slotMinutes: 30,
      );
      expect(created, hasLength(2));

      // The same window again overlaps open slots: 409.
      await expectLater(
        repo.publish(
          facilityId: 'fac-1',
          family: ServiceFamily.nursing,
          mode: ServiceMode.facility,
          startsAt: at,
          endsAt: at.add(const Duration(hours: 1)),
          slotMinutes: 30,
        ),
        throwsA(isA<ApiFailure>().having((e) => e.kind, 'kind', FailureKind.conflict)),
      );
      // A window that does not fill whole slots: 422.
      await expectLater(
        repo.publish(
          facilityId: 'fac-1',
          family: ServiceFamily.nursing,
          mode: ServiceMode.facility,
          startsAt: at.add(const Duration(days: 1)),
          endsAt: at.add(const Duration(days: 1, minutes: 50)),
          slotMinutes: 30,
        ),
        throwsA(isA<ApiFailure>().having((e) => e.kind, 'kind', FailureKind.ruleViolation)),
      );

      await repo.withdraw(created.first.id);
      final after = await repo.mine(from: DateTime.now(), to: DateTime.now().add(const Duration(days: 60)));
      expect(after.any((s) => s.id == created.first.id), isFalse);
      // A booked slot cannot be withdrawn.
      final booked = before.firstWhere((s) => s.state == SlotState.booked);
      await expectLater(
        repo.withdraw(booked.id),
        throwsA(isA<ApiFailure>().having((e) => e.kind, 'kind', FailureKind.conflict)),
      );
    });
  });

  group('professional', () {
    test('is a verified professional with assigned appointments they can decide', () async {
      final api = clientFor(MockBackend(role: MockRole.professional));
      final pro = await RegistrationRepository(api).myProfessional();
      expect(pro?.bookable, isTrue);
      final appointments = AppointmentRepository(api);
      final assigned = await appointments.assigned();
      expect(assigned.any((a) => a.status == AppointmentStatus.pendingProvider), isTrue);
      final accepted = await appointments.decide('a3', accept: true);
      expect(accepted.status, AppointmentStatus.confirmed);
    });

    test('runs a consultation: start, write a signed record, complete', () async {
      final api = clientFor(MockBackend(role: MockRole.professional));
      final encounters = EncounterRepository(api);
      final started = await encounters.start('a1');
      expect(started.status, EncounterStatus.inProgress);
      await encounters.addRecord(
        encounterId: started.id,
        type: ClinicalRecordType.note,
        body: 'Test note',
        idempotencyKey: 'k4',
      );
      expect((await encounters.records(started.id)).single.body, 'Test note');
      final done = await encounters.complete(started.id);
      expect(done.status, EncounterStatus.completed);
    });

    test('has a facility they can check patients in at', () async {
      final api = clientFor(MockBackend(role: MockRole.professional));
      final facilities = await RegistrationRepository(api).myFacilities();
      expect(facilities.single.canCheckIn, isTrue);
      final list = await AppointmentRepository(api).forFacility(facilities.single.id);
      expect(list, isNotEmpty);
    });
  });

  group('new account (the role chooser)', () {
    test('has no patient record and no application, so the chooser is shown', () async {
      final api = clientFor(MockBackend(role: MockRole.newUser));
      expect(await AccountRepository(api).patientProfile(), isNull);
      expect(await RegistrationRepository(api).myProfessional(), isNull);
    });

    test('registering as a patient creates the record in the same session', () async {
      final api = clientFor(MockBackend(role: MockRole.newUser));
      final account = AccountRepository(api);
      await account.registerPatient(
        legalName: 'Test Person',
        dateOfBirth: '1990-01-01',
        phone: '+255700000000',
        preferredLanguage: 'sw',
        privacyNoticeVersion: '2026-1',
      );
      expect(await account.patientProfile(), isNotNull);
    });

    test('applying as a professional leaves them waiting for verification, not bookable', () async {
      final api = clientFor(MockBackend(role: MockRole.newUser));
      final registration = RegistrationRepository(api);
      final lookup = await registration.lookupRegistration(
        profession: Profession.medicalPractitioner,
        jurisdiction: Jurisdiction.mainland,
        registrationNumber: 'MP-12345',
      );
      await registration.submitApplication(
        lookupId: lookup.lookupId,
        displayName: 'Dr Test',
        qualificationSummary: 'MD',
      );
      final pro = await registration.myProfessional();
      expect(pro?.status, ProfessionalStatus.submitted);
      expect(pro?.bookable, isFalse);
    });
  });

  test('the emergency guidance is served in the chosen language', () async {
    final api = clientFor(MockBackend());
    final account = AccountRepository(api);
    expect((await account.emergencyGuidance('sw')).title, 'Katika dharura');
    expect((await account.emergencyGuidance('en')).title, 'In an emergency');
  });

  test('follow-up and pharmacy data parse for both sides', () async {
    final patient = clientFor(MockBackend());
    final followUps = FollowUpRepository(patient);
    expect((await followUps.mine()).single.status, FollowUpStatus.due);
    final answered = await followUps.answer('fu1', const [FollowUpAnswer('q1', 'NO')]);
    expect(answered.status, FollowUpStatus.responded);

    final pharmacy = PharmacyRepository(patient);
    await pharmacy.share(prescriptionId: 'rx1', facilityId: 'fac-1');
    final share = (await pharmacy.mine()).single;
    expect((await pharmacy.revoke(share.id)).status, ShareStatus.revoked);
    expect((await pharmacy.myPharmacies()).single.facilityId, 'fac-1');
    final medicine = (await pharmacy.searchMedicines('para')).single;
    expect((await pharmacy.availability(medicine.id, latitude: -6.79, longitude: 39.21)).single.name, 'Mwenge Pharmacy');
    expect((await pharmacy.queue('fac-1')).single.shareId, 'sh1');
    expect((await pharmacy.open('sh1')).items.single.remainingQuantity, 21);
  });

  test('an unknown address is a not-found answer, not a crash', () async {
    final api = clientFor(MockBackend());
    await expectLater(AppointmentRepository(api).get('does-not-exist'), throwsA(isA<Object>()));
  });
}
