package tz.healthcare.modules.followup.domain.model;

import java.time.Instant;
import java.util.UUID;

/** The patient's one response. {@code redFlag} is computed by the server from the clinician's thresholds. */
public record FollowUpResponse(UUID followUpId, UUID responderUser, String answersEnc, boolean redFlag, Instant respondedAt) {
}
