package tz.healthcare.modules.followup.domain.model;

import java.time.Duration;
import java.time.Instant;

import tz.healthcare.modules.followup.domain.enums.FollowUpStatus;

/** A follow-up with the facts that belong to it. Its status is worked out here, from those facts and the clock. */
public record StoredFollowUp(FollowUp followUp, CareEpisode episode, FollowUpResponse response, FollowUpReview review,
		Instant cancelledAt) {

	/** How long after the due time the patient may still answer (a proposal for clinical governance). */
	public static final Duration ANSWER_WINDOW = Duration.ofDays(7);

	public Instant answerBy() {
		return followUp.dueAt().plus(ANSWER_WINDOW);
	}

	public FollowUpStatus statusAt(Instant now) {
		if (cancelledAt != null) {
			return FollowUpStatus.CANCELLED;
		}
		if (review != null) {
			return FollowUpStatus.REVIEWED;
		}
		if (response != null) {
			return response.redFlag() ? FollowUpStatus.NEEDS_REVIEW : FollowUpStatus.RESPONDED;
		}
		if (now.isBefore(followUp.dueAt())) {
			return FollowUpStatus.SCHEDULED;
		}
		return now.isBefore(answerBy()) ? FollowUpStatus.DUE : FollowUpStatus.MISSED;
	}
}
