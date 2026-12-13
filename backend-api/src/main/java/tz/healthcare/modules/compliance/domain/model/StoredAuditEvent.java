package tz.healthcare.modules.compliance.domain.model;

import java.time.Instant;
import java.util.UUID;

/** An audit event as stored, with its position and hash links. */
public record StoredAuditEvent(long seq, UUID id, Instant occurredAt, UUID actorUserId, String action,
		String outcome, String resourceType, String resourceId, String purpose, String correlationId,
		String detailsJson, String prevHash, String hash) {
}
