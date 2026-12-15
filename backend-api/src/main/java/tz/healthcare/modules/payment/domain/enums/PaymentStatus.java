package tz.healthcare.modules.payment.domain.enums;

import java.util.Set;

/**
 * Where a payment intent is (PRD section 13). Refund, dispute and reconciliation states arrive with the next slice.
 * A verified success may follow an expiry or a reported failure: the provider is the authority and the money is real, so
 * SUCCEEDED can be reached from EXPIRED and FAILED; the intent is flagged for a refund when its appointment can no longer
 * use the payment (docs/security/PHASE5A_THREAT_MODEL.md D7).
 */
public enum PaymentStatus {
	INITIATED, PENDING, SUCCEEDED, FAILED, EXPIRED;

	/** Still able to be paid. */
	public boolean live() {
		return this == INITIATED || this == PENDING;
	}

	/** The states from which this one can be reached; the only transitions that exist. */
	public Set<PaymentStatus> allowedFrom() {
		return switch (this) {
			case INITIATED -> Set.of();
			case PENDING -> Set.of(INITIATED);
			case SUCCEEDED -> Set.of(INITIATED, PENDING, EXPIRED, FAILED);
			case FAILED, EXPIRED -> Set.of(INITIATED, PENDING);
		};
	}

	/** The value named, or null when there is none; never throws on hostile input. */
	public static PaymentStatus parse(String name) {
		if (name == null) {
			return null;
		}
		for (PaymentStatus v : values()) {
			if (v.name().equals(name)) {
				return v;
			}
		}
		return null;
	}
}
