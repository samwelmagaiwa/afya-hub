package tz.healthcare.modules.compliance.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.compliance.domain.model.AuditChain;
import tz.healthcare.modules.compliance.domain.model.NewAuditEvent;
import tz.healthcare.modules.compliance.domain.model.StoredAuditEvent;
import tz.healthcare.modules.compliance.domain.repository.AuditRepository;

/** Audit store on the audit module's own database role. All values are bound parameters. */
@Repository
class JdbcAuditRepository implements AuditRepository {

	/** Arbitrary constant naming the advisory lock that serializes appends. */
	private static final long CHAIN_LOCK = 7_101_001L;

	private static final String COLUMNS = """
			seq, id, occurred_at, actor_user_id, action, outcome, resource_type, resource_id, purpose,
			correlation_id, details, prev_hash, hash""";

	private final JdbcClient jdbc;

	JdbcAuditRepository(@Qualifier("auditJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void append(NewAuditEvent e) {
		jdbc.sql("SELECT pg_advisory_xact_lock(:lock)").param("lock", CHAIN_LOCK).query().listOfRows();
		String previous = jdbc.sql("SELECT hash FROM audit.audit_events ORDER BY seq DESC LIMIT 1")
				.query(String.class).optional().orElse(AuditChain.GENESIS);
		jdbc.sql("""
				INSERT INTO audit.audit_events (id, occurred_at, actor_user_id, action, outcome, resource_type,
				    resource_id, purpose, correlation_id, details, prev_hash, hash)
				VALUES (:id, :at, :actor, :action, :outcome, :rtype, :rid, :purpose, :corr, :details, :prev, :hash)""")
				.param("id", e.id())
				.param("at", Timestamp.from(e.occurredAt()))
				.param("actor", e.actorUserId())
				.param("action", e.action())
				.param("outcome", e.outcome())
				.param("rtype", e.resourceType())
				.param("rid", e.resourceId())
				.param("purpose", e.purpose())
				.param("corr", e.correlationId())
				.param("details", e.detailsJson())
				.param("prev", previous)
				.param("hash", AuditChain.hash(previous, e))
				.update();
	}

	@Override
	public List<StoredAuditEvent> page(String action, UUID actorUserId, Long beforeSeq, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + """
				 FROM audit.audit_events
				WHERE (CAST(:action AS varchar) IS NULL OR action = :action)
				  AND (CAST(:actor AS uuid) IS NULL OR actor_user_id = :actor)
				  AND (CAST(:before AS bigint) IS NULL OR seq < :before)
				ORDER BY seq DESC
				LIMIT :limit""")
				.param("action", action)
				.param("actor", actorUserId)
				.param("before", beforeSeq)
				.param("limit", limit)
				.query(JdbcAuditRepository::map).list();
	}

	@Override
	public List<StoredAuditEvent> batchAfter(long afterSeq, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM audit.audit_events WHERE seq > :after ORDER BY seq LIMIT :limit")
				.param("after", afterSeq).param("limit", limit).query(JdbcAuditRepository::map).list();
	}

	private static StoredAuditEvent map(ResultSet rs, int row) throws SQLException {
		return new StoredAuditEvent(rs.getLong("seq"), rs.getObject("id", UUID.class),
				rs.getTimestamp("occurred_at").toInstant(), rs.getObject("actor_user_id", UUID.class),
				rs.getString("action"), rs.getString("outcome"), rs.getString("resource_type"),
				rs.getString("resource_id"), rs.getString("purpose"), rs.getString("correlation_id"),
				rs.getString("details"), rs.getString("prev_hash"), rs.getString("hash"));
	}
}
