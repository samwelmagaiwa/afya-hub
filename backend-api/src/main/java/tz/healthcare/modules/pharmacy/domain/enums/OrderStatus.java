package tz.healthcare.modules.pharmacy.domain.enums;

/**
 * Derived from an order's events and the clock. {@code LAPSED}: nobody decided or confirmed in time. {@code EXPIRED}: the
 * reservation ran out before the handover.
 */
public enum OrderStatus {
	SUBMITTED, ACCEPTED, CONFIRMED, READY, COMPLETED, REJECTED, CANCELLED, LAPSED, EXPIRED;

	public boolean open() {
		return this == SUBMITTED || this == ACCEPTED || this == CONFIRMED || this == READY;
	}
}
