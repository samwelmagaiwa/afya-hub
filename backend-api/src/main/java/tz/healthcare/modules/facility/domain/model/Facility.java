package tz.healthcare.modules.facility.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.facility.domain.enums.FacilityStatus;
import tz.healthcare.modules.facility.domain.enums.FacilityType;
import tz.healthcare.shared.model.Jurisdiction;

public record Facility(UUID id, String legalName, String tradingName, FacilityType type, Jurisdiction jurisdiction,
		String hfrIdentifier, String addressText, GeoPoint location, FacilityStatus status, UUID createdBy,
		Instant submittedAt, Instant decidedAt, String decisionReason, String sourceReference) {
}
