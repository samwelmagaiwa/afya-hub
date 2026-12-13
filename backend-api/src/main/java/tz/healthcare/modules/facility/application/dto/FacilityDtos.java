package tz.healthcare.modules.facility.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** Data carried in and out of the facility registry use cases. */
public final class FacilityDtos {

	private FacilityDtos() {
	}

	public record LicenceInput(String authority, String licenceType, String licenceNumber, LocalDate validTo) {
	}

	public record RegisterFacilityCommand(String legalName, String tradingName, String facilityType,
			String jurisdiction, String hfrIdentifier, String addressText, double latitude, double longitude,
			LicenceInput licence) {
	}

	public record LicenceView(String authority, String licenceType, String licenceNumber, LocalDate validTo) {
	}

	/** {@code myRole} is null for a verification officer who is not a member. */
	public record FacilityView(UUID id, String legalName, String tradingName, String facilityType,
			String jurisdiction, String hfrIdentifier, String addressText, double latitude, double longitude,
			String status, List<LicenceView> licences, String myRole) {
	}

	public record FacilityQueueItem(UUID id, String legalName, String facilityType, String jurisdiction,
			String status, Instant submittedAt) {
	}

	public record FacilityDecisionCommand(String decision, String reason, String sourceReference) {
	}

	public record AffiliationRequestCommand(String roleAtFacility, String department) {
	}

	public record AffiliationView(UUID id, String roleAtFacility, String department, String status,
			Instant requestedAt) {
	}

	public record AffiliationDecisionCommand(String decision) {
	}
}
