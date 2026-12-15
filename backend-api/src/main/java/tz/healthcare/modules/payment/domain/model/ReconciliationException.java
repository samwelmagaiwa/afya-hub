package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** A difference between a provider's statement and the platform's books, waiting for a person. */
public record ReconciliationException(UUID id, String provider, LocalDate statementDate, String kind, String itemKind,
		String providerReference, UUID intentId, Long expectedAmount, Long actualAmount, String status, String resolutionNote,
		Instant createdAt, Instant resolvedAt) {
}
