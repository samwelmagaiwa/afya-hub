package tz.healthcare.modules.compliance.application.dto;

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

/** What an authorized compliance reader sees of an audit event. Hashes are shown so exports can be checked. */
public record AuditEventView(long seq, UUID id, Instant occurredAt, UUID actorUserId, String action,
		String outcome, String resourceType, String resourceId, String correlationId, Map<String, String> details,
		String hash) {
}
