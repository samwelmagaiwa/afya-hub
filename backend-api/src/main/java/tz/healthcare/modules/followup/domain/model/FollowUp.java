package tz.healthcare.modules.followup.domain.model;

import java.time.Instant;
import java.util.UUID;

/** One scheduled follow-up. The questions (with the clinician's thresholds) are stored encrypted. */
public record FollowUp(UUID id, UUID episodeId, String channel, Instant dueAt, int questionCount, String questionsEnc,
		UUID createdBy, Instant createdAt) {
}
