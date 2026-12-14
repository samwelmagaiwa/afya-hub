package tz.healthcare.shared.ports;

import java.util.UUID;

/**
 * Outbound port implemented by the appointment module. The encounters module uses it to close the appointment when a
 * consultation is completed. Idempotent: asking again changes nothing, so a failure between the two steps heals on retry.
 */
public interface AppointmentOutcomes {

	/**
	 * Marks the appointment completed if it is confirmed, checked in or in progress and belongs to this professional.
	 *
	 * @return true if the appointment is completed after the call; false if it was left as it is (cancelled, expired,
	 *         no-show, or not this professional's)
	 */
	boolean markCompleted(UUID appointmentId, UUID professionalId, UUID actorUserId);

	/**
	 * Marks the appointment in progress because its consultation has started. A home visit must have the provider's
	 * arrival recorded first (checked in); any other appointment may be confirmed or checked in. Idempotent.
	 *
	 * @return true if the appointment is in progress after the call; false if it was left as it is (cancelled, expired,
	 *         finished, a home visit without arrival, or not this professional's)
	 */
	boolean markInProgress(UUID appointmentId, UUID professionalId, UUID actorUserId);
}
