package tz.healthcare.shared.idempotency;

import java.time.Duration;
import java.util.UUID;
import java.util.regex.Pattern;

import tz.healthcare.shared.error.DomainExceptions.RuleViolation;

/**
 * Rules for the optional {@code Idempotency-Key} header on requests that create something. A client that retries
 * after a timeout sends the same key and gets the original result instead of a duplicate. A key belongs to the
 * signed-in caller, is remembered for 24 hours, and replaying it with a different request is refused.
 */
public final class IdempotencyKey {

	public static final String HEADER = "Idempotency-Key";
	public static final Duration RETENTION = Duration.ofHours(24);
	private static final Pattern VALID = Pattern.compile("^[A-Za-z0-9_-]{8,64}$");

	/** What was remembered for a key: a keyed hash of the original request and what it created. */
	public record Stored(String requestHash, UUID resourceId) {
	}

	private IdempotencyKey() {
	}

	/** Returns the key, or null if none was sent. */
	public static String validate(String key) {
		if (key == null || key.isBlank()) {
			return null;
		}
		if (!VALID.matcher(key).matches()) {
			throw new RuleViolation("The idempotency key must be 8 to 64 letters, digits, hyphens or underscores.");
		}
		return key;
	}

	/** The same key with a different request means the client is confused; refuse rather than guess. */
	public static void requireSameRequest(Stored stored, String requestHash) {
		if (!stored.requestHash().equals(requestHash)) {
			throw new RuleViolation("The idempotency key was already used with a different request.");
		}
	}
}
