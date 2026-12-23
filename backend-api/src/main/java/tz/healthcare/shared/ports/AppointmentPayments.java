package tz.healthcare.shared.ports;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Outbound port implemented by the appointment module for the payments module: the facts a payment needs, and the one
 * change a verified payment causes. Neither module reads the other's tables (docs/security/PHASE5A_THREAT_MODEL.md D13).
 */
public interface AppointmentPayments {

	Optional<Payable> findPayable(UUID appointmentId);

	/**
	 * Confirms an appointment that was waiting for payment. Idempotent: an appointment already confirmed (or further
	 * along) reports {@code PAID}; one that was cancelled, expired or has started without payment reports
	 * {@code NOT_PAYABLE} and is left as it is.
	 */
	Result markPaid(UUID appointmentId);

	enum Result {
		PAID, NOT_PAYABLE
	}

	/**
	 * What payments needs to know. {@code patientId} is the account's patient profile that booked it: the only one who
	 * may pay. {@code status} is the appointment's own status name. {@code completedAt} is when the visit was completed, or
	 * null if it is not completed. No name, contact or address.
	 */
	record Payable(UUID appointmentId, UUID patientId, UUID professionalId, String status, long serviceAmount,
			long travelAmount, long consumablesAmount, Instant paymentDueAt, Instant startsAt, Instant completedAt) {

		public long totalAmount() {
			return serviceAmount + travelAmount + consumablesAmount;
		}
	}
}
