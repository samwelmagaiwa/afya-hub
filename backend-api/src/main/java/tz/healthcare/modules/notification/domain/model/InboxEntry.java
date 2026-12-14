package tz.healthcare.modules.notification.domain.model;

import java.time.Instant;
import java.util.UUID;

/** One line in a user's inbox: what happened and which thing it is about. No text, name, time or address. */
public record InboxEntry(UUID id, UUID userId, String kind, String subjectType, UUID subjectId, Instant createdAt,
		Instant readAt) {
}
