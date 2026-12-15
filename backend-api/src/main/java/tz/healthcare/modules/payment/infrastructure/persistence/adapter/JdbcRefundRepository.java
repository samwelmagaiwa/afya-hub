package tz.healthcare.modules.payment.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.payment.domain.enums.DisputeStatus;
import tz.healthcare.modules.payment.domain.enums.RefundReason;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;
import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.PaymentSummary;
import tz.healthcare.modules.payment.domain.model.Refund;
import tz.healthcare.modules.payment.domain.repository.RefundRepository;

/** Refunds and disputes in the {@code payments} schema, through the module's own database role. */
@Repository
class JdbcRefundRepository implements RefundRepository {

	private static final String COLUMNS = """
			id, intent_id, amount, currency, reason, source, status, requested_by, decided_by, note, decision_note,
			merchant_refund_reference, provider_refund_reference, created_at, updated_at, decided_at, submitted_at, settled_at""";
	private static final String DISPUTE_COLUMNS = """
			id, intent_id, provider, provider_dispute_id, amount, currency, status, opened_at, closed_at, updated_at""";

	private final JdbcClient jdbc;

	JdbcRefundRepository(@Qualifier("paymentsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public void insert(Refund r) {
		jdbc.sql("INSERT INTO payments.refunds (" + COLUMNS + ") VALUES (:id, :intent, :amount, :currency, :reason, :source, "
				+ ":status, :requestedBy, :decidedBy, :note, :decisionNote, :merchant, :providerRef, :created, :updated, "
				+ ":decided, :submitted, :settled)")
				.param("id", r.id()).param("intent", r.intentId()).param("amount", r.amount()).param("currency", r.currency())
				.param("reason", r.reason().name()).param("source", r.automatic() ? "AUTOMATIC" : "MANUAL")
				.param("status", r.status().name()).param("requestedBy", r.requestedBy()).param("decidedBy", r.decidedBy())
				.param("note", r.note()).param("decisionNote", r.decisionNote()).param("merchant", r.merchantRefundReference())
				.param("providerRef", r.providerRefundReference()).param("created", Timestamp.from(r.createdAt()))
				.param("updated", Timestamp.from(r.updatedAt())).param("decided", ts(r.decidedAt()))
				.param("submitted", ts(r.submittedAt())).param("settled", ts(r.settledAt())).update();
	}

	@Override
	public Optional<Refund> find(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE id = :id").param("id", id)
				.query((rs, n) -> refund(rs)).optional();
	}

	@Override
	public Optional<Refund> lock(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE id = :id FOR UPDATE").param("id", id)
				.query((rs, n) -> refund(rs)).optional();
	}

	@Override
	public Optional<Refund> findByMerchantReference(String merchantRefundReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE merchant_refund_reference = :m")
				.param("m", merchantRefundReference).query((rs, n) -> refund(rs)).optional();
	}

	@Override
	public Optional<Refund> findByProviderRefundReference(String providerRefundReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE provider_refund_reference = :r")
				.param("r", providerRefundReference).query((rs, n) -> refund(rs)).optional();
	}

	@Override
	public List<Refund> findByIntent(UUID intentId) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE intent_id = :i ORDER BY created_at, id")
				.param("i", intentId).query((rs, n) -> refund(rs)).list();
	}

	@Override
	public List<Refund> list(RefundStatus status, int limit, int offset) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.refunds WHERE (:status::text IS NULL OR status = :status) "
				+ "ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset").param("status", status == null ? null : status.name())
				.param("limit", limit).param("offset", offset).query((rs, n) -> refund(rs)).list();
	}

	@Override
	public boolean decide(UUID id, RefundStatus to, UUID decidedBy, String decisionNote, Instant at) {
		return jdbc.sql("UPDATE payments.refunds SET status = :to, decided_by = :by, decision_note = :note, decided_at = :at, "
				+ "updated_at = :at WHERE id = :id AND status = 'REQUESTED'").param("to", to.name()).param("by", decidedBy)
				.param("note", decisionNote).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean markSubmitted(UUID id, String providerRefundReference, Instant at) {
		return jdbc.sql("UPDATE payments.refunds SET status = 'SUBMITTED', provider_refund_reference = :ref, submitted_at = :at, "
				+ "updated_at = :at WHERE id = :id AND status = 'APPROVED'").param("ref", providerRefundReference)
				.param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean finish(UUID id, RefundStatus to, Instant at) {
		return jdbc.sql("UPDATE payments.refunds SET status = :to, updated_at = :at, "
				+ "settled_at = CASE WHEN :to = 'SUCCEEDED' THEN :at ELSE settled_at END WHERE id = :id AND status = 'SUBMITTED'")
				.param("to", to.name()).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public void appendHistory(UUID refundId, RefundStatus from, RefundStatus to, String actorKind, String reason, Instant at) {
		jdbc.sql("INSERT INTO payments.refund_status_history (refund_id, from_status, to_status, actor_kind, reason, at) "
				+ "VALUES (:r, :from, :to, :kind, :reason, :at)").param("r", refundId)
				.param("from", from == null ? null : from.name()).param("to", to.name()).param("kind", actorKind)
				.param("reason", reason).param("at", Timestamp.from(at)).update();
	}

	@Override
	public int countFailedAutomatic(UUID intentId) {
		return jdbc.sql("SELECT count(*) FROM payments.refunds WHERE intent_id = :i AND source = 'AUTOMATIC' AND status = 'FAILED'")
				.param("i", intentId).query(Integer.class).single();
	}

	@Override
	public PaymentSummary summary(UUID intentId) {
		return jdbc.sql("""
				SELECT
				  (SELECT COALESCE(sum(amount), 0) FROM payments.refunds WHERE intent_id = :i AND status = 'SUCCEEDED') AS refunded,
				  (SELECT COALESCE(sum(amount), 0) FROM payments.refunds
				    WHERE intent_id = :i AND status IN ('REQUESTED', 'APPROVED', 'SUBMITTED', 'SUCCEEDED'))
				  + (SELECT COALESCE(sum(amount), 0) FROM payments.disputes WHERE intent_id = :i AND status = 'LOST') AS held,
				  EXISTS (SELECT 1 FROM payments.disputes WHERE intent_id = :i AND status = 'OPEN') AS dispute_open,
				  (SELECT statement_matched_at FROM payments.payment_intents WHERE id = :i) AS matched""")
				.param("i", intentId).query((rs, n) -> {
					Timestamp matched = rs.getTimestamp("matched");
					return new PaymentSummary(rs.getLong("refunded"), rs.getLong("held"), rs.getBoolean("dispute_open"),
							matched == null ? null : matched.toInstant());
				}).single();
	}

	// ---- disputes ----

	@Override
	public Optional<Dispute> findDispute(String provider, String providerDisputeId) {
		return jdbc.sql("SELECT " + DISPUTE_COLUMNS + " FROM payments.disputes WHERE provider = :p AND provider_dispute_id = :d")
				.param("p", provider).param("d", providerDisputeId).query((rs, n) -> dispute(rs)).optional();
	}

	@Override
	public void insertDispute(Dispute d) {
		jdbc.sql("INSERT INTO payments.disputes (" + DISPUTE_COLUMNS + ") VALUES (:id, :intent, :provider, :dispute, :amount, "
				+ ":currency, :status, :opened, :closed, :updated)")
				.param("id", d.id()).param("intent", d.intentId()).param("provider", d.provider())
				.param("dispute", d.providerDisputeId()).param("amount", d.amount()).param("currency", d.currency())
				.param("status", d.status().name()).param("opened", Timestamp.from(d.openedAt())).param("closed", ts(d.closedAt()))
				.param("updated", Timestamp.from(d.updatedAt())).update();
	}

	@Override
	public boolean closeDispute(UUID id, DisputeStatus to, Instant at) {
		return jdbc.sql("UPDATE payments.disputes SET status = :to, closed_at = :at, updated_at = :at "
				+ "WHERE id = :id AND status = 'OPEN'").param("to", to.name()).param("at", Timestamp.from(at)).param("id", id)
				.update() == 1;
	}

	@Override
	public List<Dispute> findDisputesByIntent(UUID intentId) {
		return jdbc.sql("SELECT " + DISPUTE_COLUMNS + " FROM payments.disputes WHERE intent_id = :i ORDER BY opened_at, id")
				.param("i", intentId).query((rs, n) -> dispute(rs)).list();
	}

	@Override
	public List<Dispute> listDisputes(DisputeStatus status, int limit, int offset) {
		return jdbc.sql("SELECT " + DISPUTE_COLUMNS + " FROM payments.disputes WHERE (:status::text IS NULL OR status = :status) "
				+ "ORDER BY opened_at DESC, id LIMIT :limit OFFSET :offset").param("status", status == null ? null : status.name())
				.param("limit", limit).param("offset", offset).query((rs, n) -> dispute(rs)).list();
	}

	// ---- mapping ----

	private static Timestamp ts(Instant at) {
		return at == null ? null : Timestamp.from(at);
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp t = rs.getTimestamp(column);
		return t == null ? null : t.toInstant();
	}

	static Refund refund(ResultSet rs) throws SQLException {
		return new Refund(rs.getObject("id", UUID.class), rs.getObject("intent_id", UUID.class), rs.getLong("amount"),
				rs.getString("currency").strip(), RefundReason.valueOf(rs.getString("reason")),
				"AUTOMATIC".equals(rs.getString("source")), RefundStatus.valueOf(rs.getString("status")),
				rs.getObject("requested_by", UUID.class), rs.getObject("decided_by", UUID.class), rs.getString("note"),
				rs.getString("decision_note"), rs.getString("merchant_refund_reference"),
				rs.getString("provider_refund_reference"), instant(rs, "created_at"), instant(rs, "updated_at"),
				instant(rs, "decided_at"), instant(rs, "submitted_at"), instant(rs, "settled_at"));
	}

	static Dispute dispute(ResultSet rs) throws SQLException {
		return new Dispute(rs.getObject("id", UUID.class), rs.getObject("intent_id", UUID.class), rs.getString("provider"),
				rs.getString("provider_dispute_id"), rs.getLong("amount"), rs.getString("currency").strip(),
				DisputeStatus.valueOf(rs.getString("status")), instant(rs, "opened_at"), instant(rs, "closed_at"),
				instant(rs, "updated_at"));
	}
}
