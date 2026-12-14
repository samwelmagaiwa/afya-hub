package tz.healthcare.modules.nursing.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.nursing.domain.enums.DefinitionStatus;
import tz.healthcare.modules.nursing.domain.model.ProcedureDefinition;
import tz.healthcare.modules.nursing.domain.model.ProcedureRecord;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Outbound port for procedure definitions and procedure records. */
public interface ProcedureRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	// ---- definitions ----

	/** Inserts a draft with its items. Throws a conflict if the code already has a draft. */
	void insertDraft(ProcedureDefinition definition);

	/** Replaces the content and items of a draft. Returns false if it is no longer a draft. */
	boolean replaceDraft(ProcedureDefinition definition);

	Optional<ProcedureDefinition> find(UUID id);

	/** Row-locks the definition until the transaction ends, so two approvals of it take turns. */
	Optional<ProcedureDefinition> lock(UUID id);

	int nextVersion(String code);

	Optional<ProcedureDefinition> findPublishedByCode(String code);

	/** Definitions without their items, newest first. A null status means all. */
	List<ProcedureDefinition> list(DefinitionStatus status, int limit);

	/** Retires the published version of this code, if any. Returns how many were retired (0 or 1). */
	int retirePublished(String code, Instant at);

	boolean publish(UUID id, UUID approverUserId, Instant at);

	boolean retire(UUID id, Instant at);

	// ---- records ----

	/** Throws a conflict if this procedure was already recorded as performed in the encounter. */
	void insertRecord(ProcedureRecord record);

	Optional<ProcedureRecord> findRecord(UUID id);

	List<ProcedureRecord> records(UUID encounterId);
}
