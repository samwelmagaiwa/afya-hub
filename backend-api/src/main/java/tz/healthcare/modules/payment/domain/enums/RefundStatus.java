package tz.healthcare.modules.payment.domain.enums;

import java.util.EnumSet;
import java.util.Set;

/**
 * The life of a refund: requested by staff, approved by a different person, submitted to the provider, then confirmed or
 * failed. An automatic refund starts at {@code APPROVED}. {@code REJECTED}, {@code FAILED} and {@code SUCCEEDED} are final.
 */
public enum RefundStatus {
	REQUESTED, APPROVED, SUBMITTED, SUCCEEDED, FAILED, REJECTED;

	/** True while the refund holds back part of the payment: requested, approved, submitted or done. */
	public boolean holdsMoney() {
		return this != FAILED && this != REJECTED;
	}

	/** The states a refund may be moved from to reach this one. */
	public Set<RefundStatus> allowedFrom() {
		return switch (this) {
			case REQUESTED -> EnumSet.noneOf(RefundStatus.class);
			case APPROVED, REJECTED -> EnumSet.of(REQUESTED);
			case SUBMITTED -> EnumSet.of(APPROVED);
			case SUCCEEDED, FAILED -> EnumSet.of(SUBMITTED);
		};
	}

	/** The value named, or null when there is none; never throws on hostile input. */
	public static RefundStatus parse(String name) {
		if (name == null) {
			return null;
		}
		for (RefundStatus v : values()) {
			if (v.name().equals(name)) {
				return v;
			}
		}
		return null;
	}
}
