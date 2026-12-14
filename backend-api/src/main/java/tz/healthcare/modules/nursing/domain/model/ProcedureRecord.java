package tz.healthcare.modules.nursing.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.nursing.domain.enums.ProcedureOutcome;

/** A signed record of one procedure in an encounter. {@code noteEnc} is encrypted; the record is never changed. */
public record ProcedureRecord(UUID id, UUID encounterId, UUID definitionId, String definitionCode,
		int definitionVersion, UUID professionalId, String authorName, ProcedureOutcome outcome,
		boolean suitabilityChecked, boolean equipmentChecked, Boolean prescriptionVerified,
		Boolean patientItemsVerified, boolean wasteDisposed, boolean instructionsGiven, String noteEnc,
		Instant signedAt) {
}
