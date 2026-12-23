package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.PayoutStatus;

/**
 * Money going to a professional. {@code destinationMask} is the masked number it was asked for; the number itself lives only
 * encrypted on the professional's destination and is read once, to call the provider.
 */
public record Payout(UUID id, UUID professionalId, UUID requestedBy, long amount, String currency, PayoutStatus status,
		int destinationVersion, String destinationMask, String merchantPayoutReference, String provider, String providerPayoutReference,
		UUID reviewedBy, String reviewNote, Instant reviewedAt, UUID decidedBy, String decisionNote, Instant decidedAt,
		Instant createdAt, Instant updatedAt, Instant submittedAt, Instant settledAt) {
}
