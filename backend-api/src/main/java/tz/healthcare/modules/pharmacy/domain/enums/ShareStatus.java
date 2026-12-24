package tz.healthcare.modules.pharmacy.domain.enums;

/** Derived, never stored. Only {@code WAITING} and {@code PARTLY_DISPENSED} are open. */
public enum ShareStatus {
	WAITING, PARTLY_DISPENSED, DISPENSED, REVOKED, REJECTED, EXPIRED, PRESCRIPTION_ENDED;

	public boolean open() {
		return this == WAITING || this == PARTLY_DISPENSED;
	}
}
