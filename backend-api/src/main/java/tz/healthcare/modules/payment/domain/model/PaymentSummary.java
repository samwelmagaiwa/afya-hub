package tz.healthcare.modules.payment.domain.model;

import java.time.Instant;

/**
 * What has happened to a payment's money after it succeeded. {@code refunded} is refunds that are done; {@code held} also
 * counts refunds still on their way and money lost in disputes, so {@code total - held} is what can still be refunded.
 */
public record PaymentSummary(long refunded, long held, boolean disputeOpen, Instant statementMatchedAt) {

	public static final PaymentSummary NONE = new PaymentSummary(0, 0, false, null);

	public long refundable(long total) {
		return Math.max(0, total - held);
	}

	/** {@code NONE}, {@code PARTIAL} or {@code FULL}. */
	public String refundState(long total) {
		return refunded == 0 ? "NONE" : refunded >= total ? "FULL" : "PARTIAL";
	}
}
