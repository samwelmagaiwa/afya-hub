package tz.healthcare.modules.laboratory.domain.model;

import java.time.Instant;
import java.util.UUID;

/** A test of the platform list. {@code status} is DRAFT, ACTIVE or WITHDRAWN, derived from what was recorded. */
public record LabTest(UUID id, String code, String name, String specimenType, String preparation, UUID createdBy,
		Instant createdAt, String status) {

	public boolean active() {
		return "ACTIVE".equals(status);
	}
}
