package tz.healthcare.modules.pharmacy.domain.enums;

/** How a share was closed by a person or by completion. Expiry is not stored: it follows from the clock. */
public enum ShareOutcome {
	REVOKED, REJECTED, DISPENSED
}
