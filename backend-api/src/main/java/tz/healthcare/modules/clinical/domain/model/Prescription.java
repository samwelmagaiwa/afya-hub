package tz.healthcare.modules.clinical.domain.model;

import java.time.Instant;
import java.util.UUID;

/**
 * A signed prescription. Never changed once written. {@code itemsEnc} is the encrypted list of items. The patient is
 * kept as ids and a public reference, never a name or contact detail.
 */
public record Prescription(UUID id, UUID encounterId, UUID patientId, UUID subjectId, String subjectPublicId,
		UUID professionalId, String prescriberName, String professionCode, UUID facilityId, int itemCount,
		String itemsEnc, UUID replacesId, Instant issuedAt, Instant expiresAt) {
}
