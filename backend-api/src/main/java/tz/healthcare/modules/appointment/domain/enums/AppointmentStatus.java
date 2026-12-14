package tz.healthcare.modules.appointment.domain.enums;

import java.util.Set;

/**
 * Appointment states (PRD section 13). AWAITING_PAYMENT is a priced appointment the provider accepted and the patient has
 * not yet paid for; it ends by a verified payment, by cancellation, or by expiry. For a facility visit CHECKED_IN means the patient arrived; for a home visit it
 * means the provider arrived. IN_PROGRESS is set only by starting the consultation, and only completing the consultation
 * leaves it. The database refuses a state it does not list.
 */
public enum AppointmentStatus {
	PENDING_PROVIDER, AWAITING_PAYMENT, CONFIRMED, CHECKED_IN, IN_PROGRESS, RESCHEDULE_REQUESTED, COMPLETED, NO_SHOW, CANCELLED, EXPIRED;

	/** Final: nothing changes after it, and personal details kept only for the visit (an address) are erased. */
	public boolean terminal() {
		return this == COMPLETED || this == NO_SHOW || this == CANCELLED || this == EXPIRED;
	}

	/** Holds the slot and the person's time. */
	public boolean live() {
		return !terminal();
	}

	/** The states from which this one can be reached; the only transitions that exist. */
	public Set<AppointmentStatus> allowedFrom() {
		return switch (this) {
			case AWAITING_PAYMENT -> Set.of(PENDING_PROVIDER);
			case CONFIRMED -> Set.of(PENDING_PROVIDER, AWAITING_PAYMENT);
			case CHECKED_IN -> Set.of(CONFIRMED);
			case IN_PROGRESS -> Set.of(CONFIRMED, CHECKED_IN);
			case RESCHEDULE_REQUESTED -> Set.of(PENDING_PROVIDER, CONFIRMED);
			case COMPLETED -> Set.of(CONFIRMED, CHECKED_IN, IN_PROGRESS);
			// From CHECKED_IN only for a home visit (the provider came and nobody was there); the service enforces the mode.
			case NO_SHOW -> Set.of(CONFIRMED, CHECKED_IN);
			case CANCELLED -> Set.of(PENDING_PROVIDER, AWAITING_PAYMENT, CONFIRMED, RESCHEDULE_REQUESTED);
			case EXPIRED -> Set.of(PENDING_PROVIDER, AWAITING_PAYMENT, RESCHEDULE_REQUESTED);
			case PENDING_PROVIDER -> Set.of();
		};
	}
}
