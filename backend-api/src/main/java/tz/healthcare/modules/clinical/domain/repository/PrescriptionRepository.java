package tz.healthcare.modules.clinical.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.clinical.domain.model.Cancellation;
import tz.healthcare.modules.clinical.domain.model.Prescription;
import tz.healthcare.modules.clinical.domain.model.StoredPrescription;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Outbound port for prescriptions and their cancellations. */
public interface PrescriptionRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	/** Throws a rule violation if the prescription it replaces was already replaced (a race). */
	void insert(Prescription prescription);

	Optional<StoredPrescription> find(UUID id);

	List<StoredPrescription> byEncounter(UUID encounterId);

	int countByEncounter(UUID encounterId);

	/** Prescriptions of a patient (the booker), newest first. The service keeps only those the caller may see. */
	List<StoredPrescription> byPatient(UUID patientId, int limit);

	/** Returns false if the prescription was already cancelled (the primary key refuses a second). */
	boolean insertCancellation(Cancellation cancellation);
}
