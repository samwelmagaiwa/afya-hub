package tz.healthcare.modules.compliance.domain.model;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.UUID;

/**
 * The hash that links each audit event to the one before it. Every field is length-prefixed so two different
 * events can never produce the same input, and the time is cut to the database's microsecond precision so the
 * value read back hashes the same as the value written.
 */
public final class AuditChain {

	public static final String GENESIS = "0".repeat(64);

	private AuditChain() {
	}

	public static String hash(String previousHash, NewAuditEvent e) {
		return hash(previousHash, e.id(), e.occurredAt(), e.actorUserId(), e.action(), e.outcome(), e.resourceType(),
				e.resourceId(), e.purpose(), e.correlationId(), e.detailsJson());
	}

	public static String hash(String previousHash, UUID id, Instant occurredAt, UUID actor, String action,
			String outcome, String resourceType, String resourceId, String purpose, String correlationId,
			String detailsJson) {
		StringBuilder input = new StringBuilder();
		field(input, previousHash);
		field(input, id.toString());
		field(input, occurredAt.truncatedTo(ChronoUnit.MICROS).toString());
		field(input, actor == null ? null : actor.toString());
		field(input, action);
		field(input, outcome);
		field(input, resourceType);
		field(input, resourceId);
		field(input, purpose);
		field(input, correlationId);
		field(input, detailsJson);
		try {
			MessageDigest sha = MessageDigest.getInstance("SHA-256");
			return HexFormat.of().formatHex(sha.digest(input.toString().getBytes(StandardCharsets.UTF_8)));
		}
		catch (NoSuchAlgorithmException ex) {
			throw new IllegalStateException("SHA-256 is not available", ex);
		}
	}

	private static void field(StringBuilder out, String value) {
		if (value == null) {
			out.append("-1:");
		}
		else {
			out.append(value.length()).append(':').append(value);
		}
		out.append('\n');
	}
}
