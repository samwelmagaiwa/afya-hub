package tz.healthcare.modules.pharmacy.domain.model;

import java.time.Instant;
import java.util.UUID;

/** One hand-over at a counter. {@code linesEnc} is encrypted and bound to this row. */
public record Dispensing(UUID id, UUID shareId, UUID prescriptionId, UUID facilityId, UUID professionalId,
		String pharmacistName, String linesEnc, boolean counselled, Instant dispensedAt) {
}
