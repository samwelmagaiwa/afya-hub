package tz.healthcare.modules.payment.domain.enums;

/** A dispute is open until the provider reports that it was won or lost. Both are final. */
public enum DisputeStatus {
	OPEN, WON, LOST;

	/** The value named, or null when there is none; never throws on hostile input. */
	public static DisputeStatus parse(String name) {
		if (name == null) {
			return null;
		}
		for (DisputeStatus v : values()) {
			if (v.name().equals(name)) {
				return v;
			}
		}
		return null;
	}
}
