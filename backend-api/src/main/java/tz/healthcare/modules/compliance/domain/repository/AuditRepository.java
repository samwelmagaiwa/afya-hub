package tz.healthcare.modules.compliance.domain.repository;

import java.util.List;
import java.util.UUID;

import tz.healthcare.modules.compliance.domain.model.NewAuditEvent;
import tz.healthcare.modules.compliance.domain.model.StoredAuditEvent;

/** Outbound port for the audit store. There is deliberately no update and no delete. */
public interface AuditRepository {

	/** Chains the event to the previous one and stores it. Appends are serialized so the chain has no forks. */
	void append(NewAuditEvent event);

	/** Newest first. {@code beforeSeq} is the cursor: only events older than it are returned (null for the newest). */
	List<StoredAuditEvent> page(String action, UUID actorUserId, Long beforeSeq, int limit);

	/** Oldest first, for chain verification. */
	List<StoredAuditEvent> batchAfter(long afterSeq, int limit);
}
