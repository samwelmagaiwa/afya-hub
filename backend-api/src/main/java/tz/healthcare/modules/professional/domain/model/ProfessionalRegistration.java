package tz.healthcare.modules.professional.domain.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Regulator-sourced facts. The applicant cannot change them after submission; only a verification officer's
 * decision fills in validity and the source reference. The number is held encrypted.
 */
public record ProfessionalRegistration(UUID professionalId, String authorityCode, String numberEnc,
		String numberBlindIndex, String normalizedStatus, LocalDate validTo, Instant sourceCheckedAt,
		String sourceReference, String restrictions, boolean verified) {
}
