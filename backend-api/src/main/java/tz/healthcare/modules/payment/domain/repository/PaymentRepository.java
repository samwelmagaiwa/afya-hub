package tz.healthcare.modules.payment.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.PaymentStatus;
import tz.healthcare.modules.payment.domain.model.PaymentIntent;
import tz.healthcare.shared.idempotency.IdempotencyKey;

/** Outbound port for payment intents, callbacks and the ledger. */
public interface PaymentRepository {

	Optional<IdempotencyKey.Stored> findIdempotent(UUID userId, String key);

	/** Throws a conflict if a concurrent request stored the same key first. */
	void storeIdempotent(UUID userId, String key, String requestHash, UUID resourceId, Instant at);

	/** Serialises requests about one appointment until the transaction ends. */
	void lockAppointment(UUID appointmentId);

	Optional<PaymentIntent> findLiveByAppointment(UUID appointmentId);

	Optional<PaymentIntent> find(UUID id);

	/** Row-locks the intent until the transaction ends, so two callbacks about it take turns. */
	Optional<PaymentIntent> lockByMerchantReference(String merchantReference);

	String nextInvoiceNumber();

	void insert(PaymentIntent intent);

	/** Sets the provider's reference and moves INITIATED to PENDING. */
	boolean markPending(UUID id, String providerReference, Instant at);

	/** Moves the intent only if it is in one of the given states now; SUCCEEDED also stamps the settlement time. */
	boolean transition(UUID id, Set<PaymentStatus> from, PaymentStatus to, Instant at);

	void appendHistory(UUID paymentId, PaymentStatus from, PaymentStatus to, String actorKind, String reason, Instant at);

	/** True if the follow-up was set now (it is never overwritten). */
	boolean setFollowUp(UUID id, String followUp);

	// ---- callbacks ----

	/** True if this event id was new for the provider; false if it was received before. */
	boolean insertEvent(String provider, String eventId, String merchantReference, String claimedStatus, Instant at);

	Optional<String> eventOutcome(String provider, String eventId);

	void finishEvent(String provider, String eventId, String outcome, Instant at);

	/** Row-locks the intent by id: the first lock to take before touching its refunds or disputes. */
	Optional<PaymentIntent> lock(UUID id);

	Optional<PaymentIntent> findByProviderReference(String provider, String providerReference);

	/** Removes the refund follow-up once the money has gone back. */
	boolean clearFollowUp(UUID id);

	/** Successful intents flagged {@code REFUND_REQUIRED}, oldest first. */
	List<PaymentIntent> findFlagged(int limit, int maxAutomaticFailures);

	/** For staff: newest first, filters already validated. */
	List<PaymentIntent> search(PaymentStatus status, String followUp, int limit, int offset);

	// ---- ledger ----

	default void post(UUID postingId, UUID intentId, List<LedgerLine> lines, Instant at) {
		post(postingId, intentId, null, null, lines, at);
	}

	/** At most one of {@code refundId} and {@code disputeId} is set: the thing this posting records. */
	void post(UUID postingId, UUID intentId, UUID refundId, UUID disputeId, List<LedgerLine> lines, Instant at);

	/** A payout's posting: money leaves what is owed to a professional. It belongs to the payout, not to a payment. */
	void postPayout(UUID postingId, UUID payoutId, List<LedgerLine> lines, Instant at);

	record LedgerLine(String accountCode, UUID ownerRef, long debit, long credit) {
	}

	// ---- reconciliation ----

	/** Live intents past their time. */
	List<PaymentIntent> findLiveExpired(Instant now, int limit);

	/** Live intents, oldest first, to be checked against their appointment. */
	List<PaymentIntent> findLive(int limit);

	/** Successful intents with no follow-up, least recently checked first. */
	List<PaymentIntent> findSucceededToReconcile(int limit);

	void touchReconciled(UUID id, Instant at);
}
