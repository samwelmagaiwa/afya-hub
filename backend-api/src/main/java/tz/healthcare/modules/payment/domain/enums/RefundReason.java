package tz.healthcare.modules.payment.domain.enums;

import java.util.Set;

/** Why money goes back. The first two are set by the system; staff choose from the rest. */
public enum RefundReason {
	APPOINTMENT_CANCELLED, APPOINTMENT_NOT_PAYABLE, SERVICE_ISSUE, DUPLICATE_PAYMENT, GOODWILL, OTHER;

	private static final Set<RefundReason> BY_STAFF = Set.of(SERVICE_ISSUE, DUPLICATE_PAYMENT, GOODWILL, OTHER);

	public boolean chosenByStaff() {
		return BY_STAFF.contains(this);
	}

	/** The value named, or null when there is none; never throws on hostile input. */
	public static RefundReason parse(String name) {
		if (name == null) {
			return null;
		}
		for (RefundReason v : values()) {
			if (v.name().equals(name)) {
				return v;
			}
		}
		return null;
	}
}
