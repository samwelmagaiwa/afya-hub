package tz.healthcare.modules.payment.domain.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import tz.healthcare.modules.payment.domain.enums.DisputeStatus;
import tz.healthcare.modules.payment.domain.enums.RefundStatus;
import tz.healthcare.modules.payment.domain.model.Dispute;
import tz.healthcare.modules.payment.domain.model.PaymentSummary;
import tz.healthcare.modules.payment.domain.model.Refund;

/** Outbound port for refunds and disputes. Callers lock the payment first (see {@link PaymentRepository#lock}). */
public interface RefundRepository {

	void insert(Refund refund);

	Optional<Refund> find(UUID id);

	/** Row-locks the refund until the transaction ends. */
	Optional<Refund> lock(UUID id);

	Optional<Refund> findByMerchantReference(String merchantRefundReference);

	Optional<Refund> findByProviderRefundReference(String providerRefundReference);

	List<Refund> findByIntent(UUID intentId);

	/** For staff: newest first. */
	List<Refund> list(RefundStatus status, int limit, int offset);

	/** Moves REQUESTED to APPROVED or REJECTED, recording who decided; false if it was no longer REQUESTED. */
	boolean decide(UUID id, RefundStatus to, UUID decidedBy, String decisionNote, Instant at);

	/** Moves APPROVED to SUBMITTED with the provider's reference. */
	boolean markSubmitted(UUID id, String providerRefundReference, Instant at);

	/** Moves SUBMITTED to SUCCEEDED or FAILED. */
	boolean finish(UUID id, RefundStatus to, Instant at);

	void appendHistory(UUID refundId, RefundStatus from, RefundStatus to, String actorKind, String reason, Instant at);

	/** Refunds the system made on its own that did not succeed, so retries can be capped. */
	int countFailedAutomatic(UUID intentId);

	/** What has happened to the payment's money; row-lock the payment first when this decides a write. */
	PaymentSummary summary(UUID intentId);

	// ---- disputes ----
	Optional<Dispute> findDispute(String provider, String providerDisputeId);

	void insertDispute(Dispute dispute);

	/** Moves OPEN to WON or LOST; false if it was no longer open. */
	boolean closeDispute(UUID id, DisputeStatus to, Instant at);

	List<Dispute> findDisputesByIntent(UUID intentId);

	List<Dispute> listDisputes(DisputeStatus status, int limit, int offset);
}
