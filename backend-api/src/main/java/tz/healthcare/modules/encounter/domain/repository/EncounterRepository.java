package tz.healthcare.modules.encounter.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.encounter.domain.enums.EncounterStatus;
import tz.healthcare.modules.encounter.domain.model.ClinicalRecord;
import tz.healthcare.modules.encounter.domain.model.Encounter;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Outbound port for encounters and their records. Lookups that serve a caller are keyed by that caller's own ids. */
public interface EncounterRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	Optional<Encounter> find(UUID id);

	Optional<Encounter> findByAppointment(UUID appointmentId);

	/** Inserts unless the appointment already has an encounter. Returns false if it already had one. */
	boolean insertIfAbsent(Encounter encounter);

	/** Row-locks the encounter until the transaction ends, so writing a record and completing it take turns. */
	Optional<Encounter> lock(UUID id);

	/** One conditional update: only an encounter still in progress is completed. */
	boolean complete(UUID id, Instant at);

	List<Encounter> findByProfessional(UUID professionalId, EncounterStatus status, Instant from, Instant to, int limit);

	List<Encounter> findByPatient(UUID patientId, EncounterStatus status, Instant from, Instant to, int limit);

	void insertRecord(ClinicalRecord record, Instant createdAt);

	Optional<ClinicalRecord> findRecord(UUID id);

	boolean recordExists(UUID encounterId, UUID recordId);

	List<ClinicalRecord> records(UUID encounterId);

	long countRecords(UUID encounterId);
}
