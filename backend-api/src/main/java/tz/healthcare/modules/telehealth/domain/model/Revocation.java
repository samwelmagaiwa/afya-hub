package tz.healthcare.modules.telehealth.domain.model;

import java.time.Instant;
import java.util.UUID;

/** An order to remove one participant ({@code uid}) or everybody ({@code uid == null}) from a channel. */
public record Revocation(UUID id, UUID sessionId, String channel, Long uid, Instant expiresAt, int attempts) {
}
