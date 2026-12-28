package tz.healthcare.modules.patient.domain.repository;

import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;
import tz.healthcare.modules.patient.domain.model.PatientProfile;

/** Outbound port for the patient registry. Records are only ever found by the caller's own user id. */
public interface PatientRepository {

	Optional<PatientProfile> findByUserId(UUID userId);

	/** The user id behind an active profile, for addressing a notification. Nothing else is read. */
	Optional<UUID> findUserId(UUID patientId);

	/** Returns false if the user already has a profile or the public id is already taken. */
	boolean insertProfile(PatientProfile profile);

	void insertIdentity(UUID patientId, EncryptedIdentity identity);

	Optional<EncryptedIdentity> findIdentity(UUID patientId);
}
