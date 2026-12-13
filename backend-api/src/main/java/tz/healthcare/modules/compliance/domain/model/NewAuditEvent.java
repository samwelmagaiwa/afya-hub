package tz.healthcare.modules.compliance.domain.model;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

/**
 * An audit event before it is chained and stored. {@code detailsJson} is canonical (sorted keys). The time is cut to
 * microseconds here, because that is all the database keeps: the JDBC driver would otherwise round it, and the stored
 * value would no longer hash to the value the chain was built from.
 */
public record NewAuditEvent(UUID id, Instant occurredAt, UUID actorUserId, String action, String outcome,
		String resourceType, String resourceId, String purpose, String correlationId, String detailsJson) {

	public NewAuditEvent {
		occurredAt = occurredAt.truncatedTo(ChronoUnit.MICROS);
	}
}
