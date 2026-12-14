package tz.healthcare.modules.clinical.domain.model;

import java.time.Instant;

import tz.healthcare.modules.clinical.domain.enums.PrescriptionStatus;

/** A prescription with its cancellation, if any (null otherwise). */
public record StoredPrescription(Prescription prescription, Cancellation cancellation) {

	public PrescriptionStatus statusAt(Instant now) {
		if (cancellation != null) {
			return PrescriptionStatus.CANCELLED;
		}
		return now.isBefore(prescription.expiresAt()) ? PrescriptionStatus.ACTIVE : PrescriptionStatus.EXPIRED;
	}
}
