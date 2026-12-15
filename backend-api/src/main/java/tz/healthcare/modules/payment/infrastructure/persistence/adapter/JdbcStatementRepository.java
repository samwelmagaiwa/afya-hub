package tz.healthcare.modules.payment.infrastructure.persistence.adapter;

import java.sql.Date;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.model.ReconciliationException;
import tz.healthcare.modules.payment.domain.model.Refund;
import tz.healthcare.modules.payment.domain.model.StatementLine;
import tz.healthcare.modules.payment.domain.repository.StatementRepository;

/** Provider statements and reconciliation exceptions in the {@code payments} schema. */
@Repository
class JdbcStatementRepository implements StatementRepository {

	private static final String EXCEPTION_COLUMNS = """
			id, provider, statement_date, kind, item_kind, provider_reference, intent_id, expected_amount, actual_amount, status,
			resolution_note, created_at, resolved_at""";

	private final JdbcClient jdbc;

	JdbcStatementRepository(@Qualifier("paymentsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public boolean exists(String provider, LocalDate day) {
		return jdbc.sql("SELECT EXISTS (SELECT 1 FROM payments.provider_statements WHERE provider = :p AND statement_date = :d)")
				.param("p", provider).param("d", Date.valueOf(day)).query(Boolean.class).single();
	}

	@Override
	public Optional<LocalDate> lastDay(String provider) {
		return jdbc.sql("SELECT max(statement_date) FROM payments.provider_statements WHERE provider = :p").param("p", provider)
				.query((rs, n) -> rs.getDate(1) == null ? null : rs.getDate(1).toLocalDate()).optional()
				.filter(d -> d != null);
	}

	@Override
	public boolean store(UUID id, String provider, LocalDate day, List<StatementLine> lines, Instant at) {
		int inserted = jdbc.sql("INSERT INTO payments.provider_statements (id, provider, statement_date, fetched_at, line_count) "
				+ "VALUES (:id, :p, :d, :at, :n) ON CONFLICT (provider, statement_date) DO NOTHING").param("id", id)
				.param("p", provider).param("d", Date.valueOf(day)).param("at", Timestamp.from(at)).param("n", lines.size())
				.update();
		if (inserted == 0) {
			return false;
		}
		for (StatementLine l : lines) {
			jdbc.sql("INSERT INTO payments.statement_lines (statement_id, kind, provider_reference, amount, currency, occurred_at) "
					+ "VALUES (:s, :k, :r, :a, :c, :at) ON CONFLICT (statement_id, kind, provider_reference) DO NOTHING")
					.param("s", id).param("k", l.kind()).param("r", l.providerReference()).param("a", l.amount())
					.param("c", l.currency()).param("at", Timestamp.from(l.occurredAt())).update();
		}
		return true;
	}

	@Override
	public void markIntentMatched(UUID id, Instant at) {
		mark("payment_intents", id, at);
	}

	@Override
	public void markRefundMatched(UUID id, Instant at) {
		mark("refunds", id, at);
	}

	@Override
	public void markDisputeMatched(UUID id, Instant at) {
		mark("disputes", id, at);
	}

	private void mark(String table, UUID id, Instant at) {
		jdbc.sql("UPDATE payments." + table + " SET statement_matched_at = :at WHERE id = :id AND statement_matched_at IS NULL")
				.param("at", Timestamp.from(at)).param("id", id).update();
	}

	@Override
	public boolean raise(ReconciliationException e) {
		return jdbc.sql("INSERT INTO payments.reconciliation_exceptions (id, provider, statement_date, kind, item_kind, "
				+ "provider_reference, intent_id, expected_amount, actual_amount, status, created_at) VALUES (:id, :p, :d, :k, "
				+ ":ik, :ref, :intent, :expected, :actual, 'OPEN', :at) ON CONFLICT (provider, kind, item_kind, provider_reference) "
				+ "DO NOTHING").param("id", e.id()).param("p", e.provider()).param("d", Date.valueOf(e.statementDate()))
				.param("k", e.kind()).param("ik", e.itemKind()).param("ref", e.providerReference()).param("intent", e.intentId())
				.param("expected", e.expectedAmount()).param("actual", e.actualAmount())
				.param("at", Timestamp.from(e.createdAt())).update() == 1;
	}

	@Override
	public List<PaymentIntent> unmatchedIntents(String provider, Instant before, int limit) {
		return jdbc.sql("SELECT " + JdbcPaymentRepository.COLUMNS + " FROM payments.payment_intents WHERE provider = :p "
				+ "AND status = 'SUCCEEDED' AND statement_matched_at IS NULL AND settled_at < :before ORDER BY settled_at LIMIT :limit")
				.param("p", provider).param("before", Timestamp.from(before)).param("limit", limit)
				.query((rs, n) -> JdbcPaymentRepository.intent(rs)).list();
	}

	@Override
	public List<Refund> unmatchedRefunds(String provider, Instant before, int limit) {
		return jdbc.sql("SELECT r.* FROM payments.refunds r JOIN payments.payment_intents i ON i.id = r.intent_id "
				+ "WHERE i.provider = :p AND r.status = 'SUCCEEDED' AND r.statement_matched_at IS NULL AND r.settled_at < :before "
				+ "ORDER BY r.settled_at LIMIT :limit").param("p", provider).param("before", Timestamp.from(before))
				.param("limit", limit).query((rs, n) -> JdbcRefundRepository.refund(rs)).list();
	}

	@Override
	public List<Dispute> unmatchedDisputes(String provider, Instant before, int limit) {
		return jdbc.sql("SELECT * FROM payments.disputes WHERE provider = :p AND status = 'LOST' AND statement_matched_at IS NULL "
				+ "AND closed_at < :before ORDER BY closed_at LIMIT :limit").param("p", provider)
				.param("before", Timestamp.from(before)).param("limit", limit).query((rs, n) -> JdbcRefundRepository.dispute(rs))
				.list();
	}

	@Override
	public List<ReconciliationException> listExceptions(String status, int limit, int offset) {
		return jdbc.sql("SELECT " + EXCEPTION_COLUMNS + " FROM payments.reconciliation_exceptions "
				+ "WHERE (:status::text IS NULL OR status = :status) ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset")
				.param("status", status).param("limit", limit).param("offset", offset)
				.query((rs, n) -> exception(rs)).list();
	}

	@Override
	public Optional<ReconciliationException> findException(UUID id) {
		return jdbc.sql("SELECT " + EXCEPTION_COLUMNS + " FROM payments.reconciliation_exceptions WHERE id = :id").param("id", id)
				.query((rs, n) -> exception(rs)).optional();
	}

	@Override
	public boolean resolve(UUID id, UUID by, String note, Instant at) {
		return jdbc.sql("UPDATE payments.reconciliation_exceptions SET status = 'RESOLVED', resolved_by = :by, "
				+ "resolution_note = :note, resolved_at = :at WHERE id = :id AND status = 'OPEN'").param("by", by)
				.param("note", note).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public List<StatementSummary> recentStatements(int limit) {
		return jdbc.sql("""
				SELECT s.statement_date, s.provider, s.line_count, s.fetched_at,
				       (SELECT count(*) FROM payments.reconciliation_exceptions e
				         WHERE e.provider = s.provider AND e.statement_date = s.statement_date AND e.status = 'OPEN') AS open_exceptions
				FROM payments.provider_statements s ORDER BY s.statement_date DESC, s.provider LIMIT :limit""")
				.param("limit", limit).query((rs, n) -> new StatementSummary(rs.getDate("statement_date").toLocalDate(),
						rs.getString("provider"), rs.getInt("line_count"), rs.getTimestamp("fetched_at").toInstant(),
						rs.getLong("open_exceptions")))
				.list();
	}

	private static ReconciliationException exception(java.sql.ResultSet rs) throws java.sql.SQLException {
		Timestamp resolved = rs.getTimestamp("resolved_at");
		long expected = rs.getLong("expected_amount");
		Long expectedAmount = rs.wasNull() ? null : expected;
		long actual = rs.getLong("actual_amount");
		Long actualAmount = rs.wasNull() ? null : actual;
		return new ReconciliationException(rs.getObject("id", UUID.class), rs.getString("provider"),
				rs.getDate("statement_date").toLocalDate(), rs.getString("kind"), rs.getString("item_kind"),
				rs.getString("provider_reference"), rs.getObject("intent_id", UUID.class), expectedAmount, actualAmount,
				rs.getString("status"), rs.getString("resolution_note"), rs.getTimestamp("created_at").toInstant(),
				resolved == null ? null : resolved.toInstant());
	}
}
