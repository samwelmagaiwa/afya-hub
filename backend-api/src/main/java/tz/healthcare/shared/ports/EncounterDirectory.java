package tz.healthcare.shared.ports;

import java.util.Optional;
import java.util.UUID;

import tz.healthcare.shared.security.Actor;

/**
 * Outbound port implemented by the encounters module. Other clinical modules (nursing, later prescriptions) use it to
 * ask one question: may this caller see this encounter, and in what capacity? The answer is the encounters module's
 * single decision about care relationships, so the rule is not copied. Empty means "no business here"; the caller
 * answers 404.
 */
public interface EncounterDirectory {

	Optional<EncounterAccess> find(Actor actor, UUID encounterId);

	/** What another clinical module may copy from an encounter: references and public identifiers, never a name or contact. */
	record EncounterRef(UUID id, UUID appointmentId, String status, String family, String mode,
			UUID professionalId, UUID patientId, UUID subjectId, String subjectPublicId, UUID facilityId) {
	}

	/** {@code responsibleProfessional} is the encounter's own professional, verified and current; {@code patient} is the booker. */
	record EncounterAccess(EncounterRef encounter, boolean responsibleProfessional, boolean patient) {
	}
}
