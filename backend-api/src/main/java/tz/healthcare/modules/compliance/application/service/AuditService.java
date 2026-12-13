package tz.healthcare.modules.compliance.application.service;

import java.time.Instant;
import java.util.Map;
import java.util.TreeMap;
import java.util.UUID;

import org.slf4j.MDC;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import tz.healthcare.modules.compliance.domain.model.NewAuditEvent;
import tz.healthcare.modules.compliance.domain.repository.AuditRepository;
import tz.healthcare.shared.audit.AuditEntry;
import tz.healthcare.shared.audit.AuditRecorder;
import tz.healthcare.shared.web.CorrelationIdFilter;

/**
 * Writes audit events for every module. It runs in its own transaction on the audit database role, so a caller
 * that records before committing gets "audit or abort": if this fails, the caller's change is rolled back.
 */
@Service
public class AuditService implements AuditRecorder {

	private final AuditRepository repository;

	AuditService(AuditRepository repository) {
		this.repository = repository;
	}

	@Override
	@Transactional("auditTx")
	public void record(AuditEntry entry) {
		repository.append(new NewAuditEvent(UUID.randomUUID(), Instant.now(), entry.actorUserId(), entry.action(),
				entry.outcome().name(), entry.resourceType(), entry.resourceId(), entry.purpose(),
				MDC.get(CorrelationIdFilter.MDC_KEY), canonicalJson(entry.details())));
	}

	/** Flat JSON with sorted keys, so the same details always hash the same. */
	static String canonicalJson(Map<String, String> details) {
		StringBuilder json = new StringBuilder("{");
		boolean first = true;
		for (Map.Entry<String, String> e : new TreeMap<>(details).entrySet()) {
			if (!first) {
				json.append(',');
			}
			first = false;
			json.append('"').append(escape(e.getKey())).append("\":\"").append(escape(e.getValue())).append('"');
		}
		return json.append('}').toString();
	}

	private static String escape(String value) {
		StringBuilder out = new StringBuilder(value.length() + 4);
		for (int i = 0; i < value.length(); i++) {
			char c = value.charAt(i);
			switch (c) {
				case '"' -> out.append("\\\"");
				case '\\' -> out.append("\\\\");
				default -> out.append(c < 0x20 ? ' ' : c);
			}
		}
		return out.toString();
	}
}
