package tz.healthcare.modules.facility.domain.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;
import tz.healthcare.modules.facility.domain.enums.WorkArrangement;

/**
 * A professional's request to work at a facility. The facility's administrator decides; the professional cannot.
 * {@code endDate} is set only when the affiliation is not current.
 */
public record Affiliation(UUID id, UUID facilityId, UUID professionalId, UUID userId, String roleAtFacility,
		String department, AffiliationStatus status, Instant requestedAt, LocalDate startDate,
		WorkArrangement workArrangement, boolean current, LocalDate endDate) {
}
