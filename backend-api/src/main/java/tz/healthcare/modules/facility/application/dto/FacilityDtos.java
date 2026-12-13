package tz.healthcare.modules.facility.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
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

	public record LicenceView(UUID id, String authority, String licenceType, String licenceNumber, LocalDate validTo,
			String status, boolean valid) {
	}

	public record HoursInput(int weekday, LocalTime opens, LocalTime closes) {
	}

	public record HoursView(int weekday, LocalTime opens, LocalTime closes) {
	}

	/** {@code myRole} is null for a verification officer who is not a member. */
	public record FacilityView(UUID id, String legalName, String tradingName, String facilityType,
			String jurisdiction, String hfrIdentifier, String addressText, double latitude, double longitude,
			String status, List<LicenceView> licences, List<HoursView> operatingHours, boolean operational,
			String myRole) {
	}

	/** What anyone who is signed in may learn about a verified facility. No licences, no coordinates. */
	public record FacilitySummary(UUID id, String displayName, String facilityType, String jurisdiction,
			String addressText) {
	}

	public record LicenceDecisionCommand(String decision, String reason, String sourceReference) {
	}

	/** A null field means "leave unchanged"; an empty trading name clears it; an empty hours list clears the hours. */
	public record ProfileUpdateCommand(String tradingName, String addressText, Double latitude, Double longitude,
			List<HoursInput> operatingHours) {
	}

	public record ChangeView(UUID changedBy, Instant changedAt, String field, String oldValue, String newValue) {
	}

	public record BranchCommand(String name, String addressText, double latitude, double longitude) {
	}

	public record BranchView(UUID id, String name, String addressText, double latitude, double longitude,
			String status) {
	}

	public record FacilityQueueItem(UUID id, String legalName, String facilityType, String jurisdiction,
			String status, Instant submittedAt) {
	}

	public record FacilityDecisionCommand(String decision, String reason, String sourceReference) {
	}

	public record AffiliationRequestCommand(String roleAtFacility, String department, LocalDate startDate,
			String workArrangement, Boolean current, LocalDate endDate) {
	}

	public record AffiliationView(UUID id, String roleAtFacility, String department, String status,
			Instant requestedAt, LocalDate startDate, String workArrangement, boolean current, LocalDate endDate) {
	}

	public record AffiliationDecisionCommand(String decision) {
	}

	/** One service family and the ways the facility says it delivers it. */
	public record ServiceOffer(String family, java.util.List<String> modes) {
	}
}
