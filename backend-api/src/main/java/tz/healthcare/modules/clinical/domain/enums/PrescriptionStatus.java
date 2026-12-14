package tz.healthcare.modules.clinical.domain.enums;

/** Derived, never stored: cancelled if a cancellation exists, expired once the expiry has passed, otherwise active. */
public enum PrescriptionStatus {
	ACTIVE, CANCELLED, EXPIRED
}
