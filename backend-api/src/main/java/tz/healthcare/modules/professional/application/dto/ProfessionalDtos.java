package tz.healthcare.modules.professional.application.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** Data carried in and out of the professional registry use cases. */
public final class ProfessionalDtos {

	private ProfessionalDtos() {
	}

	public record LookupCommand(String profession, String jurisdiction, String registrationNumber) {
	}

	/** What the applicant learns from a lookup: the outcome and the next step, never any regulator data. */
	public record LookupView(UUID lookupId, String outcome, String nextStep, Instant expiresAt) {
	}

	public record SubmitCommand(UUID lookupId, String displayName, String qualificationSummary) {
	}

	public record ResubmitCommand(String qualificationSummary) {
	}

	/** The applicant's own view. The registration number is masked and no regulator-only facts are shown. */
	public record ProfessionalView(UUID id, String profession, String jurisdiction, String displayName,
			String qualificationSummary, String status, String registrationNumberMasked, boolean bookable,
			LocalDate licenceValidTo, String statusLabel) {
	}

	public record ReviewQueueItem(UUID id, String displayName, String profession, String jurisdiction,
			String status, Instant submittedAt, boolean duplicateClaim) {
	}

	/** The officer's view. The full registration number is needed to check the council's register. */
	public record ReviewDetail(UUID id, String displayName, String profession, String jurisdiction,
			String qualificationSummary, String status, boolean duplicateClaim, String authority,
			String registrationNumber, Instant submittedAt) {
	}

	public record DecisionCommand(String decision, String reason, String sourceReference, LocalDate licenceValidTo,
			String restrictions) {
	}
}
