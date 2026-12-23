import '../../../../core/constants/east_africa_time.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/appointment_models.dart';

/// Booking and managing appointments, for the patient, the assigned professional and a facility's staff.
///
/// Rules from the contract that live here: the patient, the provider and the facility are never sent (the
/// server takes them from the signed-in user and the slot); booking and rescheduling always carry an
/// `Idempotency-Key`; a home-visit booking carries the equipment acknowledgement and the visit address.
class AppointmentRepository {
  AppointmentRepository(this._api);
  final ApiClient _api;

  Future<Appointment> book({
    required String slotId,
    required String idempotencyKey,
    String? dependantId,
    EquipmentModel? acknowledgedEquipment,
    String? visitAddress,
  }) {
    return _api.postObject(
      '/api/v1/appointments',
      Appointment.fromJson,
      idempotencyKey: idempotencyKey,
      body: {
        'slotId': slotId,
        'dependantId': ?dependantId,
        if (acknowledgedEquipment != null) 'acknowledgedEquipment': acknowledgedEquipment.wire,
        'visitAddress': ?visitAddress,
      },
    );
  }

  /// The patient's own appointments and those of their dependants, soonest first.
  Future<List<Appointment>> mine({AppointmentStatus? status, DateTime? from, DateTime? to}) {
    return _api.getList(
      '/api/v1/appointments',
      Appointment.fromJson,
      query: {
        'status': status?.wire,
        'from': from == null ? null : isoWithEat(from),
        'to': to == null ? null : isoWithEat(to),
        'size': '100',
      },
    );
  }

  Future<Appointment> get(String id) => _api.getObject('/api/v1/appointments/$id', Appointment.fromJson);

  Future<Appointment> cancel(String id) =>
      _api.postObject('/api/v1/appointments/$id/cancel', Appointment.fromJson);

  /// Moves to another slot of the same provider. Cancels the old appointment and creates a new one that goes to
  /// the provider for approval.
  Future<Appointment> reschedule({
    required String id,
    required String slotId,
    required String idempotencyKey,
    EquipmentModel? acknowledgedEquipment,
  }) {
    return _api.postObject(
      '/api/v1/appointments/$id/reschedule',
      Appointment.fromJson,
      idempotencyKey: idempotencyKey,
      body: {
        'slotId': slotId,
        if (acknowledgedEquipment != null) 'acknowledgedEquipment': acknowledgedEquipment.wire,
      },
    );
  }

  // Assigned professional

  Future<List<Appointment>> assigned({AppointmentStatus? status, DateTime? from, DateTime? to}) {
    return _api.getList(
      '/api/v1/professionals/me/appointments',
      Appointment.fromJson,
      query: {
        'status': status?.wire,
        'from': from == null ? null : isoWithEat(from),
        'to': to == null ? null : isoWithEat(to),
        'size': '100',
      },
    );
  }

  Future<Appointment> decide(String id, {required bool accept}) => _api.postObject(
        '/api/v1/appointments/$id/decision',
        Appointment.fromJson,
        body: {'decision': accept ? 'ACCEPT' : 'DECLINE'},
      );

  Future<Appointment> requestReschedule(String id) =>
      _api.postObject('/api/v1/appointments/$id/reschedule-request', Appointment.fromJson);

  Future<Appointment> recordOutcome(String id, {required bool completed}) => _api.postObject(
        '/api/v1/appointments/$id/outcome',
        Appointment.fromJson,
        body: {'outcome': completed ? 'COMPLETED' : 'NO_SHOW'},
      );

  // Facility staff

  Future<List<FacilityAppointment>> forFacility(String facilityId, {DateTime? from, DateTime? to}) {
    return _api.getList(
      '/api/v1/facilities/$facilityId/appointments',
      FacilityAppointment.fromJson,
      query: {
        'from': from == null ? null : isoWithEat(from),
        'to': to == null ? null : isoWithEat(to),
        'size': '100',
      },
    );
  }

  /// The assigned professional says they arrived at a home visit (no location is taken). The patient is notified once.
  Future<Appointment> recordArrival(String id) =>
      _api.postObject('/api/v1/appointments/$id/arrival', Appointment.fromJson);

  /// By facility staff or the assigned professional, never the patient.
  Future<Appointment> checkIn(String id) =>
      _api.postObject('/api/v1/appointments/$id/check-in', Appointment.fromJson);
}
