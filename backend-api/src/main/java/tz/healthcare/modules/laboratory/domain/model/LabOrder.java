package tz.healthcare.modules.laboratory.domain.model;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** A referral with everything recorded about it. Result values are encrypted and bound to their row. */
public record LabOrder(UUID id, UUID encounterId, UUID patientId, UUID subjectId, String patientPublicId, UUID facilityId,
		UUID orderedBy, UUID professionalId, String clinicianName, Instant createdAt, boolean cancelled, List<UUID> testIds,
		List<Specimen> specimens, List<Result> results) {

	/** {@code received} is null until the laboratory has decided. */
	public record Specimen(UUID id, String accession, Instant collectedAt, Boolean received, String reason) {
	}

	/** One version of one test's result. */
	public record Result(UUID testId, int version, String valuesEnc, String correctionReason, UUID enteredBy,
			Instant enteredAt, Instant authorisedAt, boolean critical, Instant acknowledgedAt) {

		public boolean authorised() {
			return authorisedAt != null;
		}
	}

	public boolean specimenReceived() {
		return specimens.stream().anyMatch(s -> Boolean.TRUE.equals(s.received()));
	}

	public String status() {
		if (cancelled) {
			return "CANCELLED";
		}
		if (testIds.stream().allMatch(t -> results.stream().anyMatch(r -> r.testId().equals(t) && r.authorised()))) {
			return "COMPLETED";
		}
		if (specimenReceived()) {
			return "IN_PROGRESS";
		}
		if (specimens.isEmpty()) {
			return "ORDERED";
		}
		return specimens.getLast().received() == null ? "COLLECTED" : "RECOLLECTION_NEEDED";
	}
}
