package tz.healthcare.modules.patient.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.patient.domain.model.Dependant;
import tz.healthcare.modules.patient.domain.model.EncryptedIdentity;

/** Outbound port for dependants. A dependant is only ever found through the guardian's own patient id. */
public interface DependantRepository {

	Optional<tz.healthcare.shared.idempotency.IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	/** Returns false if the public id is already taken by any patient or dependant. */
	boolean insert(Dependant dependant, String legalNameEnc, String dateOfBirthEnc);

	List<Dependant> findByGuardian(UUID guardianPatientId);

	Optional<Dependant> find(UUID guardianPatientId, UUID dependantId);

	long countActive(UUID guardianPatientId);

	/** The encrypted name and date of birth; the phone fields are empty. */
	Optional<EncryptedIdentity> findIdentity(UUID guardianPatientId, UUID dependantId);

	boolean remove(UUID guardianPatientId, UUID dependantId, Instant at);
}
