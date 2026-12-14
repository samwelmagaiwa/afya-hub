package tz.healthcare.shared.ports;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Outbound port implemented by the appointment module. The encounters module uses it to learn what an appointment is,
 * who it is for and who is assigned, without reading the appointment tables. References only: no name, contact or
 * address. The status is the appointment's own status name.
 */
public interface AppointmentDirectory {

	Optional<AppointmentRef> find(UUID appointmentId);

	record AppointmentRef(UUID id, UUID patientId, UUID subjectId, String subjectPublicId, String subjectRelationship,
			UUID professionalId, UUID facilityId, String providerName, String family, String mode, String status,
			Instant startsAt, Instant endsAt) {
	}
}
