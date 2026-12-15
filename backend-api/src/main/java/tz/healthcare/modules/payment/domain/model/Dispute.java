package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.DisputeStatus;

/** A dispute the provider reported against a successful payment. Kept for ever; only its state moves, once. */
public record Dispute(UUID id, UUID intentId, String provider, String providerDisputeId, long amount, String currency,
		DisputeStatus status, Instant openedAt, Instant closedAt, Instant updatedAt) {
}
