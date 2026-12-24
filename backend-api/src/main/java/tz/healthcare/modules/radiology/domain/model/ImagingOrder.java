package tz.healthcare.modules.radiology.domain.model;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** A referral for one examination with everything recorded about it. Report content is encrypted and bound to its row. */
public record ImagingOrder(UUID id, UUID encounterId, UUID patientId, UUID subjectId, String patientPublicId,
		UUID facilityId, UUID examinationId, UUID orderedBy, UUID professionalId, String clinicianName, Instant createdAt,
		boolean cancelled, Instant scheduledFor, Instant performedAt, List<Report> reports) {

	public record Report(int version, String contentEnc, boolean critical, String correctionReason, String reporterName,
			Instant reportedAt, Instant acknowledgedAt) {
	}

	public String status() {
		if (cancelled) {
			return "CANCELLED";
		}
		if (!reports.isEmpty()) {
			return "REPORTED";
		}
		if (performedAt != null) {
			return "PERFORMED";
		}
		return scheduledFor == null ? "ORDERED" : "SCHEDULED";
	}
}
