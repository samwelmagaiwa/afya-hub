package tz.healthcare.modules.pharmacy.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.pharmacy.domain.enums.RejectionReason;
import tz.healthcare.modules.pharmacy.domain.enums.ShareOutcome;

/**
 * A patient's permission for one pharmacy to see and dispense one prescription.
 *
 * @param outcome null while nobody has closed it
 * @param reason  only for a rejection
 */
public record PrescriptionShare(UUID id, UUID prescriptionId, UUID patientId, UUID subjectId, String subjectPublicId,
		UUID facilityId, UUID sharedByUser, Instant sharedAt, Instant expiresAt, ShareOutcome outcome, RejectionReason reason) {
}
