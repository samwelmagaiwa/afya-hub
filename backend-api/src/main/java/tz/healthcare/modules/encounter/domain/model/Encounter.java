package tz.healthcare.modules.encounter.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.encounter.domain.enums.EncounterStatus;

/**
 * One consultation. The patient, subject, professional and facility are copied from the appointment when it starts and
 * never change. The patient is named by public reference only: no name, contact or identity document is held here.
 * {@code patientId} is the patient who booked (the guardian, for a dependant); {@code subjectId} is who was seen.
 */
public record Encounter(UUID id, UUID appointmentId, UUID patientId, UUID subjectId, String subjectPublicId,
		String subjectRelationship, UUID professionalId, String providerName, UUID facilityId, String family,
		String mode, EncounterStatus status, Instant startedAt, Instant completedAt) {
}
