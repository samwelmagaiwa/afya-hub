package tz.healthcare.modules.payment.domain.enums;

/**
 * The life of a payout: asked for by the professional, reviewed by one staff member, approved by a different one, sent to the
 * provider, then confirmed or failed. {@code SUCCEEDED}, {@code FAILED}, {@code REJECTED} and {@code CANCELLED} are final.
 */
public enum PayoutStatus {
	REQUESTED, REVIEWED, APPROVED, SUBMITTED, SUCCEEDED, FAILED, REJECTED, CANCELLED;

	/** True while the payout is still moving: only one may be open per professional. */
	public boolean open() {
		return this == REQUESTED || this == REVIEWED || this == APPROVED || this == SUBMITTED;
	}

	/** True while the payout takes its amount out of what the professional can still withdraw. */
	public boolean holdsMoney() {
		return open() || this == SUCCEEDED;
	}

	/** The value named, or null when there is none; never throws on hostile input. */
	public static PayoutStatus parse(String name) {
		if (name == null) {
			return null;
		}
		for (PayoutStatus v : values()) {
			if (v.name().equals(name)) {
				return v;
			}
		}
		return null;
	}
}
