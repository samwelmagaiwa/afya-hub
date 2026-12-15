package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.RefundReason;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;

/**
 * Money going back to the payer for one successful payment. {@code requestedBy} is a staff account for a manual refund and
 * {@code null} for an automatic one; {@code decidedBy} is never the requester. The amount never changes after the request.
 */
public record Refund(UUID id, UUID intentId, long amount, String currency, RefundReason reason, boolean automatic,
		RefundStatus status, UUID requestedBy, UUID decidedBy, String note, String decisionNote,
		String merchantRefundReference, String providerRefundReference, Instant createdAt, Instant updatedAt,
		Instant decidedAt, Instant submittedAt, Instant settledAt) {
}
