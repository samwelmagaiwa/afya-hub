package tz.healthcare.modules.facility.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.AffiliationStatus;

/** A professional's request to work at a facility. The facility's administrator decides; the professional cannot. */
public record Affiliation(UUID id, UUID facilityId, UUID professionalId, UUID userId, String roleAtFacility,
		String department, AffiliationStatus status, Instant requestedAt) {
}
