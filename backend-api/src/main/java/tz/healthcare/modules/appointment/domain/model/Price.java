package tz.healthcare.modules.appointment.domain.model;

/**
 * What a visit costs, in whole Tanzanian shillings and only whole numbers: no fractions, no floating point, one currency.
 * Travel and consumables are lines of a home visit. A price of zero is a free visit and needs no payment. Fees and taxes
 * are not modelled yet (the breakdown shows them as zero when a client asks).
 * Threat model: docs/security/PHASE5A_THREAT_MODEL.md D1.
 */
public record Price(long service, long travel, long consumables) {

	public static final long MAX_TOTAL = 10_000_000L;
	public static final String CURRENCY = "TZS";
	public static final Price FREE = new Price(0, 0, 0);

	public long total() {
		return service + travel + consumables;
	}

	public boolean isFree() {
		return total() == 0;
	}
}
