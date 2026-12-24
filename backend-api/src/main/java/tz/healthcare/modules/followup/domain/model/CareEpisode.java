package tz.healthcare.modules.followup.domain.model;

import java.time.Instant;
import java.util.UUID;

/** A care episode opened by the responsible clinician for one encounter. The title is stored encrypted. */
public record CareEpisode(UUID id, UUID encounterId, UUID patientId, UUID subjectId, String subjectPublicId,
		UUID professionalId, UUID facilityId, String titleEnc, Instant openedAt, Instant closedAt) {

	public boolean open() {
		return closedAt == null;
	}
}
