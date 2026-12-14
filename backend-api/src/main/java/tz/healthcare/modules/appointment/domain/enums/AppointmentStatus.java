package tz.healthcare.modules.appointment.domain.enums;

import java.util.Set;

/**
 * Appointment states (PRD section 13). In-progress belongs to the consultation workflow of Phase 4 and is not
 * representable yet: the database refuses a state it does not list.
 */
public enum AppointmentStatus {
	PENDING_PROVIDER, CONFIRMED, CHECKED_IN, RESCHEDULE_REQUESTED, COMPLETED, NO_SHOW, CANCELLED, EXPIRED;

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
			case CONFIRMED -> Set.of(PENDING_PROVIDER);
			case CHECKED_IN -> Set.of(CONFIRMED);
			case RESCHEDULE_REQUESTED -> Set.of(PENDING_PROVIDER, CONFIRMED);
			case COMPLETED -> Set.of(CONFIRMED, CHECKED_IN);
			case NO_SHOW -> Set.of(CONFIRMED);
			case CANCELLED -> Set.of(PENDING_PROVIDER, CONFIRMED, RESCHEDULE_REQUESTED);
			case EXPIRED -> Set.of(PENDING_PROVIDER, RESCHEDULE_REQUESTED);
			case PENDING_PROVIDER -> Set.of();
		};
	}
}
