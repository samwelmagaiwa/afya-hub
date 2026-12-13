package tz.healthcare.modules.patient.domain.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/**
 * A child or ward represented by a patient. Holds no name or date of birth: those are encrypted in the vault.
 * The authority is only {@code DECLARED} until evidence can be checked, so access stays limited to booking.
 */
public record Dependant(UUID id, UUID guardianPatientId, String publicId, String relationship,
		String authorityStatus, String accessScope, LocalDate validUntil, String status, Instant createdAt) {

	/** Active, not removed, and not past its review date. */
	public boolean isInForce(LocalDate today) {
		return "ACTIVE".equals(status) && !validUntil.isBefore(today);
	}
}
