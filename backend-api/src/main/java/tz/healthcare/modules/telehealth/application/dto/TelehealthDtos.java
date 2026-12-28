package tz.healthcare.modules.telehealth.application.dto;

import java.time.Instant;
import java.util.UUID;

public final class TelehealthDtos {

	private TelehealthDtos() {
	}

	/** What either side sees. Never the channel, a participant number, a key or a token. */
	public record SessionView(UUID id, UUID appointmentId, String status, String yourRole, String patientState,
			String providerName, String patientPublicId, String patientRelationship, Instant startsAt, Instant endsAt,
			Instant joinOpensAt, Instant joinClosesAt, String outcome, Instant endedAt) {
	}

	/** Everything needed to join, for one participant, until {@code expiresAt}. */
	public record JoinView(String appId, String channel, long uid, long otherUid, String token, Instant expiresAt,
			String mediaEncryptionMode, String mediaKey, String mediaSalt) {

		/** A record prints every field by default: this one must never reach a log. */
		@Override
		public String toString() {
			return "JoinView[redacted]";
		}
	}
}
