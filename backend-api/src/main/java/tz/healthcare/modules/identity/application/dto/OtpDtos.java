package tz.healthcare.modules.identity.application.dto;

import java.util.UUID;

/** Answers of phone sign-in. None of them holds a code or a full phone number. */
public final class OtpDtos {

	private OtpDtos() {
	}

	/** A code was sent. The times let the app show a countdown and a resend button. */
	public record ChallengeView(UUID challengeId, int validForSeconds, int resendAfterSeconds) {
	}

	/** Either a challenge or "too many": the caller turns the second into a 429. */
	public record RequestResult(ChallengeView challenge, int retryAfterSeconds) {

		public boolean limited() {
			return challenge == null;
		}
	}

	public enum VerifyStatus {
		/** The internal route is off (no key configured). The caller answers 404. */
		NOT_ENABLED,
		/** The caller did not present the right key. The caller answers 401. */
		KEY_REFUSED,
		/** Wrong, expired, used, locked, unknown or blocked: one answer for all of them. */
		FAILED,
		OK
	}

	/** The number is present only when the status is OK. */
	public record VerifyResult(VerifyStatus status, String phoneNumber) {
	}
}
