package tz.healthcare.modules.telehealth.domain.model;

import java.time.Instant;
import java.util.UUID;

import tz.healthcare.modules.telehealth.domain.enums.PatientState;
import tz.healthcare.modules.telehealth.domain.enums.SessionOutcome;
import tz.healthcare.modules.telehealth.domain.enums.SessionStatus;

/**
 * One video session of one appointment. {@code channel}, the participant numbers and {@code mediaKeyEnc} are secrets of
 * the session: they leave the server only inside a join token answer. The media key is erased when the session ends.
 */
public record TeleSession(UUID id, UUID appointmentId, UUID professionalId, String patientPublicId,
		String subjectRelationship, String providerName, Instant startsAt, Instant endsAt, String channel,
		long patientUid, long providerUid, String mediaKeyEnc, SessionStatus status, PatientState patientState,
		Instant limitsAcknowledgedAt, Instant admittedAt, SessionOutcome outcome, boolean identityConfirmed,
		Instant endedAt, Instant createdAt) {

	public boolean open() {
		return status == SessionStatus.OPEN;
	}
}
