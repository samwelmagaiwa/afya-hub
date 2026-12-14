package tz.healthcare.modules.appointment.domain.enums;

import java.util.Set;

/**
 * Appointment states (PRD section 13, figure 9). Check-in, in-progress and reschedule-requested belong to later
 * phases (encounters, reschedule) and are not representable yet: the database refuses a state it does not list.
 */
public enum AppointmentStatus {
	PENDING_PROVIDER, CONFIRMED, COMPLETED, NO_SHOW, CANCELLED, EXPIRED;

	/** Holds the slot and the person's time. */
	public boolean live() {
		return this == PENDING_PROVIDER || this == CONFIRMED;
	}

	/** The states from which this one can be reached; the only transitions that exist. */
	public Set<AppointmentStatus> allowedFrom() {
		return switch (this) {
			case CONFIRMED -> Set.of(PENDING_PROVIDER);
			case COMPLETED, NO_SHOW -> Set.of(CONFIRMED);
			case CANCELLED -> Set.of(PENDING_PROVIDER, CONFIRMED);
			case EXPIRED -> Set.of(PENDING_PROVIDER);
			case PENDING_PROVIDER -> Set.of();
		};
	}
}
