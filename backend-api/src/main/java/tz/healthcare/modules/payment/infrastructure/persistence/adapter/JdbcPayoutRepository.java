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

import tz.healthcare.modules.payment.domain.enums.PayoutStatus;
import tz.healthcare.modules.payment.domain.model.Payout;
import tz.healthcare.modules.payment.domain.model.PayoutAccount;
import tz.healthcare.modules.payment.domain.model.PayoutBalance;
import tz.healthcare.modules.payment.domain.repository.PayoutRepository;

/** Payout destinations and payouts in the {@code payments} schema, through the module's own database role. */
@Repository
class JdbcPayoutRepository implements PayoutRepository {

	private static final String ACCOUNT_COLUMNS = """
			professional_id, user_id, active_cipher, active_mask, active_blind, active_version, active_since, pending_cipher,
			pending_mask, pending_blind, pending_effective_at, created_at, updated_at""";
	private static final String COLUMNS = """
			id, professional_id, requested_by, amount, currency, status, destination_version, destination_mask,
			merchant_payout_reference, provider, provider_payout_reference, reviewed_by, review_note, reviewed_at, decided_by,
			decision_note, decided_at, created_at, updated_at, submitted_at, settled_at""";

	private final JdbcClient jdbc;

	JdbcPayoutRepository(@Qualifier("paymentsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	// ---- destinations ----

	@Override
	public Optional<PayoutAccount> findAccount(UUID professionalId) {
		return jdbc.sql("SELECT " + ACCOUNT_COLUMNS + " FROM payments.payout_accounts WHERE professional_id = :p")
				.param("p", professionalId).query((rs, n) -> account(rs)).optional();
	}

	@Override
	public Optional<PayoutAccount> lockAccount(UUID professionalId) {
		return jdbc.sql("SELECT " + ACCOUNT_COLUMNS + " FROM payments.payout_accounts WHERE professional_id = :p FOR UPDATE")
				.param("p", professionalId).query((rs, n) -> account(rs)).optional();
	}

	@Override
	public void createAccountIfAbsent(UUID professionalId, UUID userId, Instant at) {
		jdbc.sql("INSERT INTO payments.payout_accounts (professional_id, user_id, created_at, updated_at) "
				+ "VALUES (:p, :u, :at, :at) ON CONFLICT (professional_id) DO NOTHING").param("p", professionalId)
				.param("u", userId).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean numberTaken(String blind, UUID exceptProfessionalId) {
		return jdbc.sql("SELECT count(*) FROM payments.payout_accounts WHERE professional_id <> :p "
				+ "AND (active_blind = :b OR pending_blind = :b)").param("p", exceptProfessionalId).param("b", blind)
				.query(Long.class).single() > 0;
	}

	@Override
	public void setPending(UUID professionalId, String cipher, String mask, String blind, Instant effectiveAt, Instant at) {
		jdbc.sql("UPDATE payments.payout_accounts SET pending_cipher = :c, pending_mask = :m, pending_blind = :b, "
				+ "pending_effective_at = :e, updated_at = :at WHERE professional_id = :p").param("c", cipher).param("m", mask)
				.param("b", blind).param("e", Timestamp.from(effectiveAt)).param("at", Timestamp.from(at))
				.param("p", professionalId).update();
	}

	@Override
	public boolean clearPending(UUID professionalId, Instant at) {
		return jdbc.sql("UPDATE payments.payout_accounts SET pending_cipher = NULL, pending_mask = NULL, pending_blind = NULL, "
				+ "pending_effective_at = NULL, updated_at = :at WHERE professional_id = :p AND pending_cipher IS NOT NULL")
				.param("at", Timestamp.from(at)).param("p", professionalId).update() == 1;
	}

	@Override
	public boolean promotePending(UUID professionalId, Instant at) {
		return jdbc.sql("UPDATE payments.payout_accounts SET active_cipher = pending_cipher, active_mask = pending_mask, "
				+ "active_blind = pending_blind, active_version = active_version + 1, active_since = :at, "
				+ "pending_cipher = NULL, pending_mask = NULL, pending_blind = NULL, pending_effective_at = NULL, "
				+ "updated_at = :at WHERE professional_id = :p AND pending_cipher IS NOT NULL AND pending_effective_at <= :at")
				.param("at", Timestamp.from(at)).param("p", professionalId).update() == 1;
	}

	@Override
	public List<PayoutAccount> findDuePending(Instant now, int limit) {
		return jdbc.sql("SELECT " + ACCOUNT_COLUMNS + " FROM payments.payout_accounts WHERE pending_cipher IS NOT NULL "
				+ "AND pending_effective_at <= :now ORDER BY pending_effective_at LIMIT :limit")
				.param("now", Timestamp.from(now)).param("limit", limit).query((rs, n) -> account(rs)).list();
	}

	// ---- payouts ----

	@Override
	public void insert(Payout p) {
		jdbc.sql("INSERT INTO payments.payouts (id, professional_id, requested_by, amount, currency, status, destination_version, "
				+ "destination_mask, merchant_payout_reference, created_at, updated_at) VALUES (:id, :prof, :by, :amount, "
				+ ":currency, :status, :version, :mask, :merchant, :created, :updated)")
				.param("id", p.id()).param("prof", p.professionalId()).param("by", p.requestedBy()).param("amount", p.amount())
				.param("currency", p.currency()).param("status", p.status().name()).param("version", p.destinationVersion())
				.param("mask", p.destinationMask()).param("merchant", p.merchantPayoutReference())
				.param("created", Timestamp.from(p.createdAt())).param("updated", Timestamp.from(p.updatedAt())).update();
	}

	@Override
	public Optional<Payout> find(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE id = :id").param("id", id)
				.query((rs, n) -> payout(rs)).optional();
	}

	@Override
	public Optional<Payout> lock(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE id = :id FOR UPDATE").param("id", id)
				.query((rs, n) -> payout(rs)).optional();
	}

	@Override
	public Optional<Payout> findByMerchantReference(String merchantPayoutReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE merchant_payout_reference = :m")
				.param("m", merchantPayoutReference).query((rs, n) -> payout(rs)).optional();
	}

	@Override
	public Optional<Payout> findByProviderReference(String provider, String providerPayoutReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE provider = :p AND provider_payout_reference = :r")
				.param("p", provider).param("r", providerPayoutReference).query((rs, n) -> payout(rs)).optional();
	}

	@Override
	public boolean hasOpenPayout(UUID professionalId) {
		return jdbc.sql("SELECT count(*) FROM payments.payouts WHERE professional_id = :p "
				+ "AND status IN ('REQUESTED','REVIEWED','APPROVED','SUBMITTED')").param("p", professionalId)
				.query(Long.class).single() > 0;
	}

	@Override
	public List<Payout> listForProfessional(UUID professionalId, int limit, int offset) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE professional_id = :p ORDER BY created_at DESC, id "
				+ "LIMIT :limit OFFSET :offset").param("p", professionalId).param("limit", limit).param("offset", offset)
				.query((rs, n) -> payout(rs)).list();
	}

	@Override
	public List<Payout> list(PayoutStatus status, int limit, int offset) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE (:status::text IS NULL OR status = :status) "
				+ "ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset").param("status", status == null ? null : status.name())
				.param("limit", limit).param("offset", offset).query((rs, n) -> payout(rs)).list();
	}

	@Override
	public boolean review(UUID id, UUID reviewer, String note, Instant at) {
		return jdbc.sql("UPDATE payments.payouts SET status = 'REVIEWED', reviewed_by = :by, review_note = :note, "
				+ "reviewed_at = :at, updated_at = :at WHERE id = :id AND status = 'REQUESTED'").param("by", reviewer)
				.param("note", note).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean approve(UUID id, UUID decider, String note, Instant at) {
		return jdbc.sql("UPDATE payments.payouts SET status = 'APPROVED', decided_by = :by, decision_note = :note, "
				+ "decided_at = :at, updated_at = :at WHERE id = :id AND status = 'REVIEWED'").param("by", decider)
				.param("note", note).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean reject(UUID id, String stage, UUID by, String note, Instant at) {
		if ("REVIEW".equals(stage)) {
			return jdbc.sql("UPDATE payments.payouts SET status = 'REJECTED', reviewed_by = :by, review_note = :note, "
					+ "reviewed_at = :at, updated_at = :at WHERE id = :id AND status = 'REQUESTED'").param("by", by)
					.param("note", note).param("at", Timestamp.from(at)).param("id", id).update() == 1;
		}
		return jdbc.sql("UPDATE payments.payouts SET status = 'REJECTED', decided_by = :by, decision_note = :note, "
				+ "decided_at = :at, updated_at = :at WHERE id = :id AND status = 'REVIEWED'").param("by", by)
				.param("note", note).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean cancel(UUID id, Instant at) {
		return jdbc.sql("UPDATE payments.payouts SET status = 'CANCELLED', updated_at = :at WHERE id = :id "
				+ "AND status IN ('REQUESTED','REVIEWED')").param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean markSubmitted(UUID id, String provider, String providerPayoutReference, Instant at) {
		return jdbc.sql("UPDATE payments.payouts SET status = 'SUBMITTED', provider = :provider, provider_payout_reference = :ref, "
				+ "submitted_at = :at, updated_at = :at WHERE id = :id AND status = 'APPROVED'").param("provider", provider)
				.param("ref", providerPayoutReference)
				.param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public boolean finish(UUID id, PayoutStatus to, Instant at) {
		return jdbc.sql("UPDATE payments.payouts SET status = :to, settled_at = :at, updated_at = :at WHERE id = :id "
				+ "AND status = 'SUBMITTED'").param("to", to.name()).param("at", Timestamp.from(at)).param("id", id).update() == 1;
	}

	@Override
	public void appendHistory(UUID payoutId, PayoutStatus from, PayoutStatus to, String actorKind, String reason, Instant at) {
		jdbc.sql("INSERT INTO payments.payout_status_history (payout_id, from_status, to_status, actor_kind, reason, at) "
				+ "VALUES (:id, :from, :to, :kind, :reason, :at)").param("id", payoutId)
				.param("from", from == null ? null : from.name()).param("to", to.name()).param("kind", actorKind)
				.param("reason", reason).param("at", Timestamp.from(at)).update();
	}

	// ---- what is owed ----

	@Override
	public PayoutBalance balance(UUID professionalId, Instant cutoff) {
		long[] earned = jdbc.sql("""
				SELECT
				  COALESCE(SUM(CASE WHEN t.completed IS NOT NULL AND t.completed <= :cutoff AND NOT t.disputed THEN t.net END), 0),
				  COALESCE(SUM(CASE WHEN t.completed IS NOT NULL AND t.completed > :cutoff AND NOT t.disputed THEN t.net END), 0),
				  COALESCE(SUM(CASE WHEN t.completed IS NULL THEN t.net END), 0),
				  COALESCE(SUM(CASE WHEN t.completed IS NOT NULL AND t.disputed THEN t.net END), 0)
				FROM (
				  SELECT p.id, p.service_completed_at AS completed, SUM(l.credit - l.debit) AS net,
				         EXISTS (SELECT 1 FROM payments.disputes d WHERE d.intent_id = p.id AND d.status = 'OPEN') AS disputed
				    FROM payments.ledger_entries l JOIN payments.payment_intents p ON p.id = l.intent_id
				   WHERE l.account_code = 'PAYABLE_PROVIDER' AND l.owner_ref = :prof AND p.status = 'SUCCEEDED'
				   GROUP BY p.id, p.service_completed_at
				) t""").param("prof", professionalId).param("cutoff", Timestamp.from(cutoff))
				.query((rs, n) -> new long[] { rs.getLong(1), rs.getLong(2), rs.getLong(3), rs.getLong(4) }).single();
		long committed = jdbc.sql("SELECT COALESCE(SUM(amount), 0) FROM payments.payouts WHERE professional_id = :p "
				+ "AND status IN ('REQUESTED','REVIEWED','APPROVED','SUBMITTED','SUCCEEDED')").param("p", professionalId)
				.query(Long.class).single();
		return new PayoutBalance(earned[0], earned[1], earned[2], earned[3], committed);
	}

	@Override
	public boolean setServiceCompleted(UUID intentId, Instant completedAt) {
		return jdbc.sql("UPDATE payments.payment_intents SET service_completed_at = :at WHERE id = :id "
				+ "AND service_completed_at IS NULL").param("at", Timestamp.from(completedAt)).param("id", intentId)
				.update() == 1;
	}

	// ---- statements ----

	@Override
	public List<Payout> unmatchedPayouts(String provider, Instant settledBefore, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payouts WHERE provider = :p AND status = 'SUCCEEDED' "
				+ "AND statement_matched_at IS NULL AND settled_at < :before ORDER BY settled_at LIMIT :limit")
				.param("p", provider).param("before", Timestamp.from(settledBefore))
				.param("limit", limit).query((rs, n) -> payout(rs)).list();
	}

	@Override
	public void markPayoutMatched(UUID id, Instant at) {
		jdbc.sql("UPDATE payments.payouts SET statement_matched_at = :at WHERE id = :id AND statement_matched_at IS NULL")
				.param("at", Timestamp.from(at)).param("id", id).update();
	}

	// ---- notification outbox ----

	@Override
	public void enqueueNotification(String kind, UUID recipientUserId, UUID subjectId, Instant at) {
		jdbc.sql("INSERT INTO payments.notification_outbox (kind, recipient_user_id, subject_id, created_at) "
				+ "VALUES (:k, :u, :s, :at)").param("k", kind).param("u", recipientUserId).param("s", subjectId)
				.param("at", Timestamp.from(at)).update();
	}

	@Override
	public List<OutboxRow> claimNotifications(int limit) {
		return jdbc.sql("SELECT id, kind, recipient_user_id, subject_id FROM payments.notification_outbox "
				+ "WHERE sent_at IS NULL AND attempts < 10 ORDER BY id LIMIT :limit FOR UPDATE SKIP LOCKED").param("limit", limit)
				.query((rs, n) -> new OutboxRow(rs.getLong(1), rs.getString(2), rs.getObject(3, UUID.class),
						rs.getObject(4, UUID.class)))
				.list();
	}

	@Override
	public void markNotificationSent(long id, Instant at) {
		jdbc.sql("UPDATE payments.notification_outbox SET sent_at = :at WHERE id = :id").param("at", Timestamp.from(at))
				.param("id", id).update();
	}

	@Override
	public void markNotificationFailed(long id) {
		jdbc.sql("UPDATE payments.notification_outbox SET attempts = attempts + 1 WHERE id = :id").param("id", id).update();
	}

	// ---- rows ----

	private static PayoutAccount account(ResultSet rs) throws SQLException {
		return new PayoutAccount(rs.getObject("professional_id", UUID.class), rs.getObject("user_id", UUID.class),
				rs.getString("active_cipher"), rs.getString("active_mask"), rs.getString("active_blind"),
				rs.getInt("active_version"), instant(rs, "active_since"), rs.getString("pending_cipher"),
				rs.getString("pending_mask"), rs.getString("pending_blind"), instant(rs, "pending_effective_at"),
				instant(rs, "created_at"), instant(rs, "updated_at"));
	}

	private static Payout payout(ResultSet rs) throws SQLException {
		return new Payout(rs.getObject("id", UUID.class), rs.getObject("professional_id", UUID.class),
				rs.getObject("requested_by", UUID.class), rs.getLong("amount"), rs.getString("currency").strip(),
				PayoutStatus.valueOf(rs.getString("status")), rs.getInt("destination_version"), rs.getString("destination_mask"),
				rs.getString("merchant_payout_reference"), rs.getString("provider"), rs.getString("provider_payout_reference"),
				rs.getObject("reviewed_by", UUID.class), rs.getString("review_note"), instant(rs, "reviewed_at"),
				rs.getObject("decided_by", UUID.class), rs.getString("decision_note"), instant(rs, "decided_at"),
				instant(rs, "created_at"), instant(rs, "updated_at"), instant(rs, "submitted_at"), instant(rs, "settled_at"));
	}

	private static Instant instant(ResultSet rs, String column) throws SQLException {
		Timestamp t = rs.getTimestamp(column);
		return t == null ? null : t.toInstant();
	}
}
