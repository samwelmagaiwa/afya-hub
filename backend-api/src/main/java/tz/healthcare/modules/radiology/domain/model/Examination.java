package tz.healthcare.modules.radiology.domain.model;

import java.time.Instant;
import java.util.UUID;

/** An examination of the platform list. {@code status} is DRAFT, ACTIVE or WITHDRAWN, derived from what was recorded. */
public record Examination(UUID id, String code, String name, String modality, String preparation, UUID createdBy,
		Instant createdAt, String status) {

	public boolean active() {
		return "ACTIVE".equals(status);
	}
}
