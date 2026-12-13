package tz.healthcare.modules.compliance.application.service;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.compliance.application.dto.AuditEventView;
import tz.healthcare.modules.compliance.application.dto.ChainVerification;
import tz.healthcare.modules.compliance.application.port.AuditDetailsReader;
import tz.healthcare.modules.compliance.domain.model.AuditChain;
import tz.healthcare.modules.compliance.domain.model.StoredAuditEvent;
import tz.healthcare.modules.compliance.domain.repository.AuditRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditOutcome;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.security.CurrentActor;

/**
 * Read side of the audit trail. Reading the audit trail is itself recorded, so a compliance reader cannot browse
 * unobserved.
 */
@Service
public class AuditQueryService {

	private static final int MAX_PAGE = 100;
	private static final int VERIFY_BATCH = 500;

	private final AuditRepository repository;
	private final AuditRecorder audit;
	private final AuditDetailsReader detailsReader;

	AuditQueryService(AuditRepository repository, AuditRecorder audit, AuditDetailsReader detailsReader) {
		this.repository = repository;
		this.audit = audit;
		this.detailsReader = detailsReader;
	}

	// Not read-only: recording the read joins this transaction and writes.
	@Transactional("auditTx")
	public List<AuditEventView> events(String action, UUID actorUserId, Long beforeSeq, int size) {
		int limit = Math.max(1, Math.min(size, MAX_PAGE));
		List<AuditEventView> events = repository.page(action, actorUserId, beforeSeq, limit).stream()
				.map(e -> new AuditEventView(e.seq(), e.id(), e.occurredAt(), e.actorUserId(), e.action(), e.outcome(),
						e.resourceType(), e.resourceId(), e.correlationId(), detailsReader.read(e.detailsJson()), e.hash()))
				.toList();
		audit.record(AuditEntry.of("AUDIT_READ", AuditOutcome.SUCCESS,
				CurrentActor.require().userId(), "audit", null, Map.of()));
		return events;
	}

	/** Walks the whole chain and reports the first event whose link or hash does not match. */
	@Transactional(value = "auditTx", readOnly = true)
	public ChainVerification verifyChain() {
		String expectedPrev = AuditChain.GENESIS;
		long checked = 0;
		long cursor = 0;
		while (true) {
			List<StoredAuditEvent> batch = repository.batchAfter(cursor, VERIFY_BATCH);
			if (batch.isEmpty()) {
				break;
			}
			for (StoredAuditEvent e : batch) {
				String recomputed = AuditChain.hash(e.prevHash(), e.id(), e.occurredAt(), e.actorUserId(), e.action(),
						e.outcome(), e.resourceType(), e.resourceId(), e.purpose(), e.correlationId(), e.detailsJson());
				if (!e.prevHash().equals(expectedPrev) || !recomputed.equals(e.hash())) {
					return new ChainVerification(false, checked, e.seq());
				}
				expectedPrev = e.hash();
				checked++;
				cursor = e.seq();
			}
		}
		return new ChainVerification(true, checked, null);
	}
}
