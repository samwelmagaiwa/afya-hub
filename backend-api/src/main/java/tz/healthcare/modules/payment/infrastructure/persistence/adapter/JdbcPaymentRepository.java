package tz.healthcare.modules.payment.infrastructure.persistence.adapter;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.modules.payment.domain.repository.PaymentRepository;
import tz.healthcare.shared.error.DomainExceptions.Conflict;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Payment intents, callbacks and the ledger in the {@code payments} schema, through the module's own database role. */
@Repository
class JdbcPaymentRepository implements PaymentRepository {

	static final String COLUMNS = """
			id, appointment_id, payer_user_id, patient_id, professional_id, provider, merchant_reference, provider_reference,
			invoice_number, service_amount, travel_amount, consumables_amount, platform_fee_amount, tax_amount, total_amount,
			currency, status, follow_up, created_at, updated_at, expires_at, settled_at""";

	private final JdbcClient jdbc;

	JdbcPaymentRepository(@Qualifier("paymentsJdbc") JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	@Override
	public Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key) {
		return jdbc.sql("SELECT request_hash, resource_id FROM payments.idempotency_keys WHERE user_id = :u AND idem_key = :k")
				.param("u", userId).param("k", key)
				.query((rs, n) -> new IdempotencyKey.Stored(rs.getString("request_hash"), rs.getObject("resource_id", UUID.class)))
				.optional();
	}

	@Override
	public void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at) {
		try {
			jdbc.sql("INSERT INTO payments.idempotency_keys (user_id, idem_key, request_hash, resource_id, created_at) "
					+ "VALUES (:u, :k, :h, :r, :at)").param("u", userId).param("k", key).param("h", requestHash)
					.param("r", resourceId).param("at", Timestamp.from(at)).update();
		}
		catch (DuplicateKeyException ex) {
			throw new Conflict("The same request is already being processed. Retry shortly.");
		}
	}

	@Override
	public void lockAppointment(UUID appointmentId) {
		jdbc.sql("SELECT pg_advisory_xact_lock(hashtextextended(:a, 0))").param("a", "payment|" + appointmentId)
				.query().singleRow();
	}

	@Override
	public Optional<PaymentIntent> findLiveByAppointment(UUID appointmentId) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE appointment_id = :a "
				+ "AND status IN ('INITIATED', 'PENDING')").param("a", appointmentId)
				.query((rs, n) -> intent(rs)).optional();
	}

	@Override
	public Optional<PaymentIntent> find(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE id = :id").param("id", id)
				.query((rs, n) -> intent(rs)).optional();
	}

	@Override
	public Optional<PaymentIntent> lockByMerchantReference(String merchantReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE merchant_reference = :m FOR UPDATE")
				.param("m", merchantReference).query((rs, n) -> intent(rs)).optional();
	}

	@Override
	public String nextInvoiceNumber() {
		Long n = jdbc.sql("SELECT nextval('payments.invoice_seq')").query(Long.class).single();
		return "INV-" + java.time.Year.now(java.time.ZoneOffset.UTC) + "-" + String.format("%07d", n);
	}

	@Override
	public void insert(PaymentIntent i) {
		jdbc.sql("INSERT INTO payments.payment_intents (" + COLUMNS + ") VALUES (:id, :appointment, :payer, :patient, "
				+ ":professional, :provider, :merchant, :providerRef, :invoice, :service, :travel, :consumables, :fee, :tax, "
				+ ":total, :currency, :status, :followUp, :created, :updated, :expires, :settled)")
				.param("id", i.id()).param("appointment", i.appointmentId()).param("payer", i.payerUserId())
				.param("patient", i.patientId()).param("professional", i.professionalId()).param("provider", i.provider())
				.param("merchant", i.merchantReference()).param("providerRef", i.providerReference())
				.param("invoice", i.invoiceNumber()).param("service", i.serviceAmount()).param("travel", i.travelAmount())
				.param("consumables", i.consumablesAmount()).param("fee", i.platformFeeAmount()).param("tax", i.taxAmount())
				.param("total", i.totalAmount()).param("currency", i.currency()).param("status", i.status().name())
				.param("followUp", i.followUp()).param("created", Timestamp.from(i.createdAt()))
				.param("updated", Timestamp.from(i.updatedAt())).param("expires", Timestamp.from(i.expiresAt()))
				.param("settled", i.settledAt() == null ? null : Timestamp.from(i.settledAt())).update();
	}

	@Override
	public boolean markPending(UUID id, String providerReference, Instant at) {
		return jdbc.sql("UPDATE payments.payment_intents SET status = 'PENDING', provider_reference = :ref, updated_at = :at "
				+ "WHERE id = :id AND status = 'INITIATED'").param("ref", providerReference).param("at", Timestamp.from(at))
				.param("id", id).update() == 1;
	}

	@Override
	public boolean transition(UUID id, Set<PaymentStatus> from, PaymentStatus to, Instant at) {
		return jdbc.sql("UPDATE payments.payment_intents SET status = :to, updated_at = :at, "
				+ "settled_at = CASE WHEN :to = 'SUCCEEDED' THEN :at ELSE settled_at END "
				+ "WHERE id = :id AND status IN (:from)").param("to", to.name()).param("at", Timestamp.from(at))
				.param("id", id).param("from", from.stream().map(Enum::name).collect(Collectors.toList())).update() == 1;
	}

	@Override
	public void appendHistory(UUID paymentId, PaymentStatus from, PaymentStatus to, String actorKind, String reason,
			Instant at) {
		jdbc.sql("INSERT INTO payments.payment_status_history (payment_id, from_status, to_status, actor_kind, reason, at) "
				+ "VALUES (:p, :from, :to, :kind, :reason, :at)").param("p", paymentId)
				.param("from", from == null ? null : from.name()).param("to", to.name()).param("kind", actorKind)
				.param("reason", reason).param("at", Timestamp.from(at)).update();
	}

	@Override
	public boolean setFollowUp(UUID id, String followUp) {
		return jdbc.sql("UPDATE payments.payment_intents SET follow_up = :f WHERE id = :id AND follow_up IS NULL")
				.param("f", followUp).param("id", id).update() == 1;
	}

	@Override
	public boolean insertEvent(String provider, String eventId, String merchantReference, String claimedStatus, Instant at) {
		return jdbc.sql("INSERT INTO payments.webhook_events (provider, event_id, merchant_reference, claimed_status, received_at) "
				+ "VALUES (:p, :e, :m, :c, :at) ON CONFLICT (provider, event_id) DO NOTHING").param("p", provider)
				.param("e", eventId).param("m", merchantReference).param("c", claimedStatus)
				.param("at", Timestamp.from(at)).update() == 1;
	}

	@Override
	public Optional<String> eventOutcome(String provider, String eventId) {
		return jdbc.sql("SELECT outcome FROM payments.webhook_events WHERE provider = :p AND event_id = :e")
				.param("p", provider).param("e", eventId).query(String.class).optional();
	}

	@Override
	public void finishEvent(String provider, String eventId, String outcome, Instant at) {
		jdbc.sql("UPDATE payments.webhook_events SET outcome = :o, processed_at = :at WHERE provider = :p AND event_id = :e")
				.param("o", outcome).param("at", Timestamp.from(at)).param("p", provider).param("e", eventId).update();
	}

	@Override
	public Optional<PaymentIntent> lock(UUID id) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE id = :id FOR UPDATE").param("id", id)
				.query((rs, n) -> intent(rs)).optional();
	}

	@Override
	public Optional<PaymentIntent> findByProviderReference(String provider, String providerReference) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE provider = :p AND provider_reference = :r")
				.param("p", provider).param("r", providerReference).query((rs, n) -> intent(rs)).optional();
	}

	@Override
	public boolean clearFollowUp(UUID id) {
		return jdbc.sql("UPDATE payments.payment_intents SET follow_up = NULL WHERE id = :id AND follow_up IS NOT NULL")
				.param("id", id).update() == 1;
	}

	@Override
	public List<PaymentIntent> findFlagged(int limit, int maxAutomaticFailures) {
		// Only payments the system can act on now: nothing already on its way, no open dispute, failure limit not reached.
		// Otherwise a handful of stuck payments would sit at the head of the queue and starve the rest.
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents p WHERE p.status = 'SUCCEEDED' "
				+ "AND p.follow_up = 'REFUND_REQUIRED' "
				+ "AND NOT EXISTS (SELECT 1 FROM payments.refunds r WHERE r.intent_id = p.id "
				+ "AND r.status IN ('REQUESTED','APPROVED','SUBMITTED')) "
				+ "AND NOT EXISTS (SELECT 1 FROM payments.disputes d WHERE d.intent_id = p.id AND d.status = 'OPEN') "
				+ "AND (SELECT count(*) FROM payments.refunds r WHERE r.intent_id = p.id AND r.source = 'AUTOMATIC' "
				+ "AND r.status = 'FAILED') < :maxFailures "
				+ "ORDER BY p.settled_at LIMIT :limit").param("limit", limit).param("maxFailures", maxAutomaticFailures)
				.query((rs, n) -> intent(rs)).list();
	}

	@Override
	public List<PaymentIntent> search(PaymentStatus status, String followUp, int limit, int offset) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE (:status::text IS NULL OR status = :status) "
				+ "AND (:followUp::text IS NULL OR follow_up = :followUp) ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset")
				.param("status", status == null ? null : status.name()).param("followUp", followUp).param("limit", limit)
				.param("offset", offset).query((rs, n) -> intent(rs)).list();
	}

	@Override
	public void post(UUID postingId, UUID intentId, UUID refundId, UUID disputeId, List<LedgerLine> lines, Instant at) {
		for (LedgerLine l : lines) {
			jdbc.sql("INSERT INTO payments.ledger_entries (posting_id, intent_id, refund_id, dispute_id, account_code, owner_ref, "
					+ "debit, credit, currency, posted_at) VALUES (:posting, :intent, :refund, :dispute, :account, :owner, "
					+ ":debit, :credit, 'TZS', :at)")
					.param("posting", postingId).param("intent", intentId).param("refund", refundId)
					.param("dispute", disputeId).param("account", l.accountCode())
					.param("owner", l.ownerRef()).param("debit", l.debit()).param("credit", l.credit())
					.param("at", Timestamp.from(at)).update();
		}
	}

	@Override
	public void postPayout(UUID postingId, UUID payoutId, List<LedgerLine> lines, Instant at) {
		for (LedgerLine l : lines) {
			jdbc.sql("INSERT INTO payments.ledger_entries (posting_id, payout_id, account_code, owner_ref, debit, credit, currency, "
					+ "posted_at) VALUES (:posting, :payout, :account, :owner, :debit, :credit, 'TZS', :at)")
					.param("posting", postingId).param("payout", payoutId).param("account", l.accountCode())
					.param("owner", l.ownerRef()).param("debit", l.debit()).param("credit", l.credit())
					.param("at", Timestamp.from(at)).update();
		}
	}

	@Override
	public List<PaymentIntent> findLiveExpired(Instant now, int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE status IN ('INITIATED', 'PENDING') "
				+ "AND expires_at <= :now ORDER BY expires_at LIMIT :limit").param("now", Timestamp.from(now))
				.param("limit", limit).query((rs, n) -> intent(rs)).list();
	}

	@Override
	public List<PaymentIntent> findLive(int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE status IN ('INITIATED', 'PENDING') "
				+ "ORDER BY created_at LIMIT :limit").param("limit", limit).query((rs, n) -> intent(rs)).list();
	}

	@Override
	public List<PaymentIntent> findSucceededToReconcile(int limit) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payments.payment_intents WHERE status = 'SUCCEEDED' AND follow_up IS NULL "
				+ "AND service_completed_at IS NULL ORDER BY reconciled_at NULLS FIRST LIMIT :limit").param("limit", limit)
				.query((rs, n) -> intent(rs)).list();
	}

	@Override
	public void touchReconciled(UUID id, Instant at) {
		jdbc.sql("UPDATE payments.payment_intents SET reconciled_at = :at WHERE id = :id").param("at", Timestamp.from(at))
				.param("id", id).update();
	}

	static PaymentIntent intent(ResultSet rs) throws SQLException {
		Timestamp settled = rs.getTimestamp("settled_at");
		return new PaymentIntent(rs.getObject("id", UUID.class), rs.getObject("appointment_id", UUID.class),
				rs.getObject("payer_user_id", UUID.class), rs.getObject("patient_id", UUID.class),
				rs.getObject("professional_id", UUID.class), rs.getString("provider"), rs.getString("merchant_reference"),
				rs.getString("provider_reference"), rs.getString("invoice_number"), rs.getLong("service_amount"),
				rs.getLong("travel_amount"), rs.getLong("consumables_amount"), rs.getLong("platform_fee_amount"),
				rs.getLong("tax_amount"), rs.getLong("total_amount"), rs.getString("currency").strip(),
				PaymentStatus.valueOf(rs.getString("status")), rs.getString("follow_up"),
				rs.getTimestamp("created_at").toInstant(), rs.getTimestamp("updated_at").toInstant(),
				rs.getTimestamp("expires_at").toInstant(), settled == null ? null : settled.toInstant());
	}
}
